package clientbundle

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"strings"
	"time"

	"go.yaml.in/yaml/v3"
)

const DefaultAutomaticGroup = "zn.default.auto"

type ServiceSpec struct {
	AI                                     bool
	GroupName, AutomaticGroup, ManualGroup string
	AllowedProxies, AIAutoProxies          []string
}

type Prepared struct {
	ReturnRoute    *ReturnRouteSpec
	MetadataDigest string
	Document       []byte
	Bundle         *Bundle
	Digest         string
	Services       []ServiceSpec
}

func Prepare(body []byte, account, overlay string, now time.Time) (*Prepared, string) {
	validated, code := Parse(body, account, now)
	if code != "" {
		return nil, code
	}
	var root struct {
		Data struct {
			Routing struct {
				UIGroups json.RawMessage `json:"ui_groups"`
				Services []struct {
					ID        string   `json:"id"`
					Kind      string   `json:"kind"`
					Providers []string `json:"providers"`
					Countries []string `json:"allowed_countries"`
				} `json:"services"`
				Nodes []struct {
					ID       string   `json:"id"`
					Enabled  bool     `json:"enabled"`
					Services []string `json:"services"`
					Revision string   `json:"revision"`
					Egress   struct {
						Country                  string `json:"country"`
						Source                   string `json:"source"`
						Verified                 bool   `json:"verified"`
						ConfigurationFingerprint any    `json:"configuration_fingerprint"`
					} `json:"final_egress"`
				} `json:"nodes"`
			} `json:"routing"`
		} `json:"data"`
	}
	if json.Unmarshal(body, &root) != nil {
		return nil, "invalid_bundle_metadata"
	}
	var config, preferences map[string]any
	if yaml.Unmarshal([]byte(validated.Bundle.Connection.Document), &config) != nil ||
		(overlay != "" && yaml.Unmarshal([]byte(overlay), &preferences) != nil) {
		return nil, "invalid_connection_yaml"
	}
	fingerprints := map[string]string{}
	allNames := make([]string, 0, len(validated.Bundle.Outbounds)+1)
	for _, outbound := range validated.Bundle.Outbounds {
		allNames = append(allNames, outbound.Name)
		if fingerprint, ok := outbound.ConfigurationFingerprint.(string); ok && validConfigurationFingerprint(fingerprint) {
			fingerprints[outbound.ID] = fingerprint
		}
	}
	allNames = append(allNames, "DIRECT")
	groups := config["proxy-groups"].([]any)
	managed := map[string]map[string]any{}
	services := make([]ServiceSpec, 0, len(root.Data.Routing.Services))
	for index, service := range root.Data.Routing.Services {
		if !contains([]string{"ai", "media", "general", "domestic"}, service.Kind) ||
			len(service.Providers) == 0 || len(service.Countries) == 0 {
			return nil, "invalid_bundle_metadata"
		}
		original := validated.Bundle.Routing.Services[index]
		candidates := []string{}
		for _, node := range root.Data.Routing.Nodes {
			if !node.Enabled || !node.Egress.Verified ||
				!QualifiedEgress(node.Egress.Source, node.Egress.ConfigurationFingerprint, fingerprints[node.ID]) ||
				!contains(node.Services, service.ID) || !contains(service.Countries, node.Egress.Country) ||
				len(node.Egress.Country) != 2 || node.Revision == "" ||
				(node.Egress.Source == "operator_allowlist" && !SafeText(node.Revision)) ||
				(service.Kind == "ai" && node.Egress.Country == "HK") {
				continue
			}
			if name := validated.Names[node.ID]; name != "" {
				candidates = append(candidates, name)
			}
		}
		var aiAutoProxies []string
		autoMembers := candidates
		manualMembers := allNames
		isAI := service.Kind == "ai"
		if isAI {
			aiAutoProxies = allNames[:len(allNames)-1]
			autoMembers = aiAutoProxies
			manualMembers = append([]string{"DIRECT", "REJECT"}, aiAutoProxies...)
		}
		managed[original.Group] = map[string]any{"name": original.Group, "type": "select",
			"proxies": []string{original.Auto, original.Manual, "DIRECT"}}
		managed[original.Auto] = map[string]any{"name": original.Auto, "type": "select",
			"proxies": append([]string{"REJECT"}, autoMembers...)}
		managed[original.Manual] = map[string]any{"name": original.Manual, "type": "select",
			"proxies": manualMembers}
		services = append(services, ServiceSpec{AI: isAI, GroupName: original.Group,
			AutomaticGroup: original.Auto, ManualGroup: original.Manual, AllowedProxies: candidates, AIAutoProxies: aiAutoProxies})
	}
	nextGroups := make([]any, 0, len(groups)+2*len(services))
	for _, value := range groups {
		group := value.(map[string]any)
		name := group["name"].(string)
		if replacement := managed[name]; replacement != nil {
			nextGroups = append(nextGroups, replacement)
			delete(managed, name)
		} else {
			nextGroups = append(nextGroups, group)
		}
	}
	for _, service := range services {
		nextGroups = append(nextGroups, managed[service.AutomaticGroup], managed[service.ManualGroup])
	}
	nextGroups = addDefaultAutomaticGroup(config["rules"], nextGroups, validated, services)
	config["proxy-groups"] = nextGroups
	protected := false
	if source, ok := config["dns"].(map[string]any); ok {
		if version, present := source["x-zolnit-managed-doh"]; present {
			if version != 1 {
				return nil, "invalid_managed_dns_version"
			}
			protected = true
		}
	}
	if protected {
		if code := mergeManagedDNS(config, preferences["dns"]); code != "" {
			return nil, code
		}
	}
	for key, value := range preferences {
		switch key {
		case "proxies", "proxy-groups", "sub-rules":
		case "dns":
			if !protected {
				if dns, ok := value.(map[string]any); ok {
					delete(dns, "x-zolnit-managed-doh")
				}
				config[key] = value
			}
		case "rules":
			additional, ok := value.([]any)
			server, serverOK := config["rules"].([]any)
			if !ok || !serverOK {
				return nil, "invalid_connection_overlay"
			}
			config[key] = append(additional, server...)
		default:
			config[key] = value
		}
	}
	for _, key := range []string{"x-zolnit-routing", "zolnit-routing"} {
		delete(config, key)
	}
	if retired := prepareReturnRoute(root.Data.Routing.UIGroups, validated.Bundle, groups); retired != nil {
		hidden := map[string]bool{retired.GroupName: true}
		for _, option := range retired.Options {
			hidden[option.Target] = true
		}
		for _, dispatch := range retired.Dispatches {
			hidden[dispatch.GroupName] = true
		}
		for name := range defaultRuleTargets(config["rules"]) {
			delete(hidden, name)
		}
		delete(hidden, DefaultAutomaticGroup)
		for _, service := range services {
			delete(hidden, service.GroupName)
			delete(hidden, service.AutomaticGroup)
			delete(hidden, service.ManualGroup)
		}
		for _, entry := range nextGroups {
			group := entry.(map[string]any)
			if !hidden[group["name"].(string)] {
				continue
			}
			delete(group, "use")
			group["type"] = "select"
			group["proxies"] = []string{"DIRECT"}
			group["hidden"] = true
		}
	}
	document, err := yaml.Marshal(config)
	if err != nil {
		return nil, "invalid_connection_yaml"
	}
	hash := sha256.Sum256(append(append([]byte{}, body...), []byte(overlay)...))
	var raw struct {
		Data struct {
			Routing map[string]any `json:"routing"`
		} `json:"data"`
	}
	_ = json.Unmarshal(body, &raw)
	var metadataValue any = raw.Data.Routing
	if len(fingerprints) > 0 {
		metadataValue = map[string]any{"outbound_fingerprints": fingerprints, "routing": raw.Data.Routing}
	}
	metadata, _ := json.Marshal(metadataValue)
	metadataHash := sha256.Sum256(metadata)
	return &Prepared{Document: document, Bundle: validated.Bundle, Digest: hex.EncodeToString(hash[:]),
		MetadataDigest: hex.EncodeToString(metadataHash[:]),
		Services:       services}, ""
}

func defaultRuleTargets(rawRules any) map[string]bool {
	rules, _ := rawRules.([]any)
	defaults := map[string]bool{}
	for _, raw := range rules {
		rule, _ := raw.(string)
		if kind, name, ok := strings.Cut(rule, ","); ok &&
			strings.EqualFold(strings.TrimSpace(kind), "MATCH") && !strings.Contains(name, ",") {
			defaults[strings.TrimSpace(name)] = true
		}
	}
	return defaults
}

func addDefaultAutomaticGroup(rawRules any, groups []any, validated *Validated, services []ServiceSpec) []any {
	const automatic = DefaultAutomaticGroup
	defaults := defaultRuleTargets(rawRules)
	if len(defaults) != 1 || validated.Proxies[automatic] != nil {
		return groups
	}
	for _, service := range services {
		if defaults[service.GroupName] || defaults[service.AutomaticGroup] || defaults[service.ManualGroup] ||
			service.GroupName == automatic || service.AutomaticGroup == automatic || service.ManualGroup == automatic {
			return groups
		}
	}
	byName := map[string]map[string]any{}
	var primary map[string]any
	for _, raw := range groups {
		group := raw.(map[string]any)
		name := group["name"].(string)
		byName[name] = group
		if defaults[name] {
			primary = group
		}
	}
	if primary["type"] != "select" || byName[automatic] != nil {
		return groups
	}
	members, _ := primary["proxies"].([]any)
	candidates := []string{}
	for _, raw := range members {
		name, _ := raw.(string)
		switch byName[name]["type"] {
		case "url-test", "fallback":
			return groups
		}
		if validated.Proxies[name] != nil && !contains(candidates, name) {
			candidates = append(candidates, name)
		}
	}
	if len(candidates) == 0 {
		return groups
	}
	primary["proxies"] = append([]any{automatic}, members...)
	return append(groups, map[string]any{
		"name": automatic, "type": "select", "proxies": append([]string{"REJECT"}, candidates...),
	})
}

func contains(values []string, target string) bool {
	for _, value := range values {
		if value == target {
			return true
		}
	}
	return false
}

func validConfigurationFingerprint(value string) bool {
	if len(value) != 64 {
		return false
	}
	for _, c := range value {
		if !(c >= '0' && c <= '9' || c >= 'a' && c <= 'f') {
			return false
		}
	}
	return true
}

// QualifiedEgress checks operator proof against the authorized outbound snapshot.
func QualifiedEgress(source string, proof any, authorized string) bool {
	switch source {
	case "operator_verified", "egress_probe":
		return true
	case "operator_allowlist":
		fingerprint, ok := proof.(string)
		return ok && validConfigurationFingerprint(fingerprint) && fingerprint == authorized
	}
	return false
}
