package core

import (
	"core/clientbundle"
	"encoding/json"
	"os"
	"testing"
	"time"

	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
	"go.yaml.in/yaml/v3"
)

func TestRetiredReturnRouteProducerGroupsCannotChangeRouting(t *testing.T) {
	body, err := os.ReadFile("../packages/zolnit_client/test/fixtures/ui-groups-bundle-producer-v1.json")
	if err != nil {
		t.Fatal(err)
	}
	envelope, err := json.Marshal(map[string]json.RawMessage{"data": body})
	if err != nil {
		t.Fatal(err)
	}
	prepared, code := clientbundle.Prepare(envelope, "account-1", "{}", time.Unix(1001, 0))
	if code != "" {
		t.Fatal(code)
	}
	var roles struct {
		Routing struct {
			Groups []struct {
				ID      string `json:"id"`
				Group   string `json:"group"`
				Options []struct {
					Target string `json:"target"`
				} `json:"options"`
			} `json:"ui_groups"`
		} `json:"routing"`
	}
	if err := json.Unmarshal(body, &roles); err != nil {
		t.Fatal(err)
	}
	if len(roles.Routing.Groups) != 1 || roles.Routing.Groups[0].ID != "return_route" {
		t.Fatal("missing producer role")
	}
	role := roles.Routing.Groups[0]
	var doc struct {
		Groups []struct {
			Name    string   `yaml:"name"`
			Type    string   `yaml:"type"`
			Members []string `yaml:"proxies"`
			Hidden  bool     `yaml:"hidden"`
		} `yaml:"proxy-groups"`
	}
	if err := yaml.Unmarshal(prepared.Document, &doc); err != nil {
		t.Fatal(err)
	}
	direct := directNode("DIRECT")
	proxies := map[string]constant.Proxy{"DIRECT": direct, "REJECT": rejectNode()}
	retired := map[string]bool{role.Group: true}
	for _, option := range role.Options {
		retired[option.Target] = true
	}
	for _, group := range doc.Groups {
		if !retired[group.Name] {
			continue
		}
		if !group.Hidden || group.Type != "select" || len(group.Members) != 1 || group.Members[0] != "DIRECT" {
			t.Fatalf("retired group is still active: %+v", group)
		}
		proxies[group.Name] = selectorOver(t, group.Name, direct)
	}
	selector := proxies[role.Group]
	if selector == nil {
		t.Fatal("rules lost the retired selector")
	}
	ai := selectorOver(t, "zn.service.ai", direct, proxies["REJECT"])
	proxies[ai.Name()] = ai
	tunnel.UpdateProxies(proxies, nil)
	t.Cleanup(func() { settleMessageBatcher(); tunnel.UpdateProxies(nil, nil) })
	for _, option := range role.Options {
		result := handleChangeProxy(&ChangeProxyParams{GroupName: role.Group, ProxyName: option.Target})
		if result.Message == "" || groupNow(t, selector) != "DIRECT" {
			t.Fatalf("retired return option %q changed the selector", option.Target)
		}
	}
	if groupNow(t, ai) != "DIRECT" {
		t.Fatal("retiring return routes altered the AI selector")
	}
}
