"""Check discovery cadence and stale descriptor handling without desktop data."""
import json
import subprocess
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "island"))
import monitor


class CollectorTests(unittest.TestCase):
    def test_batched_requests_use_latest_metric(self):
        with subprocess.Popen([sys.executable, "-B", monitor.__file__],
                              stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
            try:
                proc.stdin.write(b"overview\ncpu\nbattery\n")
                proc.stdin.flush()
                import select
                self.assertTrue(select.select([proc.stdout], [], [], 5)[0])
                self.assertEqual(json.loads(proc.stdout.readline())["detail"], "battery")
            finally:
                proc.terminate()

    @patch("monitor.subprocess.run")
    def test_socket_identity(self, run):
        owners = {}
        run.return_value.stdout = 'users:(("browser",pid=4,fd=7)) ino:5 sk:a bytes_sent:1'
        self.assertTrue(monitor.tcp_bytes(owners, True))
        run.return_value.stdout = 'ino:5 sk:a bytes_sent:3 bytes_received:2'
        self.assertEqual(list(monitor.tcp_bytes(owners, False).values()), [(2, 3)])
        self.assertNotIn("p", run.call_args.args[0][1])
        run.return_value.stdout = 'ino:5 sk:b bytes_sent:9'
        self.assertEqual(monitor.tcp_bytes(owners, False), {})

    @patch("monitor.read")
    def test_drm_reuse(self, read):
        info = "drm-client-id: 123\ndrm-pdev: card0\ndrm-engine-render: 20 ns"
        read.side_effect = [info, "browser", info, ""]
        descriptors = [("proc", "4"), ("proc", "5")]
        self.assertEqual(monitor.gpu_clients(descriptors), {("card0", "123", "browser"): 20})
        self.assertEqual(monitor.gpu_clients(descriptors[:1]), {})

    @patch("monitor.temperatures", return_value={})
    @patch("monitor.drm_descriptors", return_value=[("proc", "7")])
    @patch("monitor.gpu_clients", return_value={})
    @patch("monitor.tcp_bytes", return_value={})
    def test_discover_and_release(self, tcp, gpu, discover, temps):
        sampler = monitor.Sampler()
        sampler.poll("gpu")
        sampler.poll("gpu")
        self.assertEqual(temps.call_count, 1)
        self.assertEqual(gpu.call_count, 2)
        self.assertEqual(discover.call_count, 1)
        sampler.rediscover_at = 0
        sampler.poll("gpu")
        self.assertEqual(discover.call_count, 2)
        sampler.poll("network")
        self.assertEqual(sampler.descriptors, [])
        tcp.assert_not_called()
        sampler.poll("down")
        sampler.poll("down")
        self.assertEqual([c.args[1] for c in tcp.call_args_list], [True, False])


if __name__ == "__main__":
    unittest.main()
