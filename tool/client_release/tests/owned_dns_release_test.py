import json
from pathlib import Path
import re
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import assemble_release as release

ROOT = Path(__file__).resolve().parents[3]

class OwnedDnsReleaseTest(unittest.TestCase):
    def test_preflight_accepts_strict_policy_without_a_device_environment(self):
        self.assertIs(release.check_owned_dns_release(ROOT)['strict'], True)

    def test_cloud_build_and_archive_define_are_the_same_strict_policy(self):
        source = (ROOT / 'packages/zolnit_client/lib/src/owned_dns_config.dart').read_text()
        value = re.search(r"r'([^']+)'", source).group(1)
        self.assertIs(json.loads(value)['strict'], True)
        workflow = (ROOT / '.github/workflows/cloud-build.yml').read_text()
        self.assertEqual(workflow.count("'" + value + "'"), 2)
        commands = [line for line in workflow.splitlines() if 'flutter build' in line and 'ZOLNIT_CLIENT_BUNDLE=' in line]
        self.assertGreaterEqual(len(commands), 3)
        self.assertTrue(all('--dart-define=ZOLNIT_OWNED_DNS=' in line for line in commands))
        self.assertEqual(workflow.count("echo 'owned_dns=strict-v1'"), 2)

    def test_origin_routes_cover_native_verification_rewards_and_apple_billing(self):
        caddyfile = (ROOT / 'tool/httpdns_enrollment/ops/Caddyfile').read_text()
        client = re.search(r'@client\s*\{([^}]+)\}', caddyfile)
        self.assertIsNotNone(client)
        paths = {
            path
            for line in client.group(1).splitlines()
            if line.lstrip().startswith('path ')
            for path in line.split()[1:]
        }
        self.assertTrue({
            '/api/v1/passport/comm/sendEmailVerify',
            '/api/v1/zolnit-rewards/config',
            '/api/v1/zolnit-rewards/gift-card/check',
            '/api/v1/zolnit-rewards/gift-card/redeem',
            '/api/v1/zolnit-rewards/gift-card/history',
            '/api/v1/zolnit-rewards/referral-offer',
            '/api/v1/zolnit-apple/config',
            '/api/v1/zolnit-apple/prepare',
            '/api/v1/zolnit-apple/verify',
        }.issubset(paths))

if __name__ == '__main__':
    unittest.main()
