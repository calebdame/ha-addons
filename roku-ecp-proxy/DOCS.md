# Roku ECP Proxy

Set `target` to the router port forward (`<router WAN IP>:8060`) and `roku_ip` to the TV's address behind the router, start the add-on, then reconfigure the Roku integration to host `127.0.0.1`.

Test from the SSH add-on: `curl http://127.0.0.1:8060/query/device-info` should return the TV's device info.
