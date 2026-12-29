# Roku ECP Proxy

Set `target` to the router port forward (`<router WAN IP>:8060`) and `roku_ip` to the TV's address behind the router, start the add-on, then reconfigure the Roku integration to host `127.0.0.1`.

Test from the SSH add-on: `curl http://127.0.0.1:8060/query/device-info` should return the TV's device info.

## More than one TV

Add a port forward on the router for each extra TV (for example WAN port 8061 to the second TV's port 8060), then add an `extra_tvs` entry:

```yaml
extra_tvs:
  - listen_ip: 127.0.0.2
    target: 192.168.0.58:8061
    roku_ip: 192.168.8.187
```

Point that TV's Roku integration at `127.0.0.2`. Test: `curl http://127.0.0.2:8060/query/device-info`.
