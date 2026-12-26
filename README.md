# fhempy-docker
Docker Containers with [fhempy](https://github.com/fhempy/fhempy) which can be connected to [FHEM](https://fhem.de/)

# Every fhempy module comes as a seperate image.
If you want two modules, you have to start two containers.


* Debian trixie (slim Python base image)
* Python 3.13.18
* fhempy 2.39.0
* Platforms: `linux/amd64`, `linux/arm64`, `linux/arm/v7`

On a Raspberry Pi 5 (64 bit OS) docker pulls the `linux/arm64` variant automatically. The `linux/arm/v7` images are not able to start there.

The module `piper` is not built for `linux/arm/v7`: its dependency `lameenc` has no armv7 wheel and no source distribution on PyPI.


# Image tags

The version of the images is the fhempy version they contain.

| Tag | Content |
|-----|---------|
| `X.Y.Z` | newest build of fhempy X.Y.Z |
| `X.Y.Z.N` | N-th rebuild of fhempy X.Y.Z (e.g. new base image) |
| `X` | newest build of fhempy major version X |
| `latest` | newest build |

# How to use with docker-compose

Running fhempy in a docker environment is done by starting the container and connect it within the same network as your fhem container: 
Example is assuming, that your FHEM network is named `net` and already defined as in [fhem-docker](https://github.com/fhem/fhem-docker/blob/dev/docker-compose.yml)

```
  fhempy-googleweather:
    container_name: fhempy-googleweather
    networks:
      - net
    image: ghcr.io/fhem/fhempy-docker_google_weather:2.39.0

  fhempy-mqtt:
    container_name: fhempy-mqtt
    networks:
      - net
    image: ghcr.io/fhem/fhempy-docker_mqtt_ha_discovery:2.39.0
 ```

The image name is `ghcr.io/fhem/fhempy-docker_<module>` (see the table below).
Give every container a fixed name (`container_name`), you need it in the FHEM definition.

To start your container right away:
    
    docker run -d --name fhempy-googleweather ghcr.io/fhem/fhempy-docker_google_weather:2.39.0

# How the containers are connected to FHEM

As noted in the upstream repository, fhempy runs not in the same container as fhem.
So you have to follow, the remote peer setup instructions.

```mermaid
flowchart LR
    subgraph fhem["FHEM container"]
        d1["fhempy device<br/>weather<br/>(google_weather)"]
        d2["fhempy device<br/>mqtt<br/>(mqtt_ha_discovery)"]
        io1["BindingsIo<br/>fhempy_weather"]
        io2["BindingsIo<br/>fhempy_mqtt"]
        d1 -- "IODev" --> io1
        d2 -- "IODev" --> io2
    end
    subgraph c1["Container fhempy-googleweather"]
        m1["fhempy with<br/>google_weather only"]
    end
    subgraph c2["Container fhempy-mqtt"]
        m2["fhempy with<br/>mqtt_ha_discovery only"]
    end
    io1 -- "WebSocket, port 15733<br/>(opened by FHEM)" --> m1
    io2 -- "WebSocket, port 15733<br/>(opened by FHEM)" --> m2
```

- Every container runs **one** module and listens on port `15733`. FHEM opens the connection to it.
- In FHEM you need **one `BindingsIo` per container**. It only is the connection, it does not know the module.
- The module is chosen by the `fhempy` device (`define <name> fhempy <module> ...`). The attribute `IODev` decides **which container** handles this device.
- Containers only contain the dependencies of their own module and can not install anything at runtime. A device which is handled by the wrong container fails with `Module failed to load: <module> ... No module named '...'`.

Example:
- Containers are named `fhempy-googleweather` and `fhempy-mqtt`
- FHEM and fhempy are on the same network
- Containernames can bei resolved via DNS

In FHEM a `BindingsIo` definition must be defined for each container, pointing to the container name:
```
define fhempy_weather BindingsIo fhempy-googleweather:15733 fhempy
define fhempy_mqtt BindingsIo fhempy-mqtt:15733 fhempy
```

Wait until both devices are in state `opened`, then define the fhempy devices and set `IODev` directly:
```
define weather fhempy google_weather Berlin
attr weather IODev fhempy_weather

define mqtt fhempy mqtt_ha_discovery
attr mqtt IODev fhempy_mqtt
```

Check with `list <device>` that `IODev` is the `BindingsIo` of the right container. If you define the device before the `BindingsIo` is `opened`, the state `fhempy server offline` can stay in the device although the connection works. Check the container log, if you are not sure.

## Automatically created `fhempy_peer_<IP>` devices

fhempy announces itself via mDNS. After the first container is connected, it searches the network for other fhempy containers which are not yet connected to FHEM and creates a `BindingsIo` named `fhempy_peer_<IP>` (with the IP address, not the container name) for each of them.
This is meant for fhempy instances in the same local network, but it is not needed if you define the containers by name:
- If such a peer already exists, defining your own `BindingsIo` for the same container fails with `already defined and using the same port`. Use the peer (you can `rename` it) or define yours first.
- If a container gets a new IP address (e.g. after recreating it), the peer points to whatever container has this IP now. Prefer `BindingsIo` definitions with the container name or use fixed IP addresses.
- Deleting a `BindingsIo` can stop the corresponding container, restart it afterwards.

# Supported Modules and their image

| Module | Image name  |
|------|-------|
| alphaesscloud | ghcr.io/fhem/fhempy-docker_alphaesscloud:2.39.0,ghcr.io/fhem/fhempy-docker_alphaesscloud:v2.39.0,ghcr.io/fhem/fhempy-docker_alphaesscloud:2,ghcr.io/fhem/fhempy-docker_alphaesscloud:latest |
| appliance_monitor | ghcr.io/fhem/fhempy-docker_appliance_monitor:2.39.0,ghcr.io/fhem/fhempy-docker_appliance_monitor:v2.39.0,ghcr.io/fhem/fhempy-docker_appliance_monitor:2,ghcr.io/fhem/fhempy-docker_appliance_monitor:latest |
| arp_presence | ghcr.io/fhem/fhempy-docker_arp_presence:2.39.0,ghcr.io/fhem/fhempy-docker_arp_presence:v2.39.0,ghcr.io/fhem/fhempy-docker_arp_presence:2,ghcr.io/fhem/fhempy-docker_arp_presence:latest |
| autodiscovery | ghcr.io/fhem/fhempy-docker_autodiscovery:2.39.0,ghcr.io/fhem/fhempy-docker_autodiscovery:v2.39.0,ghcr.io/fhem/fhempy-docker_autodiscovery:2,ghcr.io/fhem/fhempy-docker_autodiscovery:latest |
| ble_fitness | ghcr.io/fhem/fhempy-docker_ble_fitness:2.39.0,ghcr.io/fhem/fhempy-docker_ble_fitness:v2.39.0,ghcr.io/fhem/fhempy-docker_ble_fitness:2,ghcr.io/fhem/fhempy-docker_ble_fitness:latest |
| ble_monitor | ghcr.io/fhem/fhempy-docker_ble_monitor:2.39.0,ghcr.io/fhem/fhempy-docker_ble_monitor:v2.39.0,ghcr.io/fhem/fhempy-docker_ble_monitor:2,ghcr.io/fhem/fhempy-docker_ble_monitor:latest |
| ble_presence | ghcr.io/fhem/fhempy-docker_ble_presence:2.39.0,ghcr.io/fhem/fhempy-docker_ble_presence:v2.39.0,ghcr.io/fhem/fhempy-docker_ble_presence:2,ghcr.io/fhem/fhempy-docker_ble_presence:latest |
| ble_reset | ghcr.io/fhem/fhempy-docker_ble_reset:2.39.0,ghcr.io/fhem/fhempy-docker_ble_reset:v2.39.0,ghcr.io/fhem/fhempy-docker_ble_reset:2,ghcr.io/fhem/fhempy-docker_ble_reset:latest |
| blue_connect | ghcr.io/fhem/fhempy-docker_blue_connect:2.39.0,ghcr.io/fhem/fhempy-docker_blue_connect:v2.39.0,ghcr.io/fhem/fhempy-docker_blue_connect:2,ghcr.io/fhem/fhempy-docker_blue_connect:latest |
| bmw | ghcr.io/fhem/fhempy-docker_bmw:2.39.0,ghcr.io/fhem/fhempy-docker_bmw:v2.39.0,ghcr.io/fhem/fhempy-docker_bmw:2,ghcr.io/fhem/fhempy-docker_bmw:latest |
| bose_soundtouch | ghcr.io/fhem/fhempy-docker_bose_soundtouch:2.39.0,ghcr.io/fhem/fhempy-docker_bose_soundtouch:v2.39.0,ghcr.io/fhem/fhempy-docker_bose_soundtouch:2,ghcr.io/fhem/fhempy-docker_bose_soundtouch:latest |
| bt_presence | ghcr.io/fhem/fhempy-docker_bt_presence:2.39.0,ghcr.io/fhem/fhempy-docker_bt_presence:v2.39.0,ghcr.io/fhem/fhempy-docker_bt_presence:2,ghcr.io/fhem/fhempy-docker_bt_presence:latest |
| chefbbq | ghcr.io/fhem/fhempy-docker_chefbbq:2.39.0,ghcr.io/fhem/fhempy-docker_chefbbq:v2.39.0,ghcr.io/fhem/fhempy-docker_chefbbq:2,ghcr.io/fhem/fhempy-docker_chefbbq:latest |
| dashboard | ghcr.io/fhem/fhempy-docker_dashboard:2.39.0,ghcr.io/fhem/fhempy-docker_dashboard:v2.39.0,ghcr.io/fhem/fhempy-docker_dashboard:2,ghcr.io/fhem/fhempy-docker_dashboard:latest |
| ddnssde | ghcr.io/fhem/fhempy-docker_ddnssde:2.39.0,ghcr.io/fhem/fhempy-docker_ddnssde:v2.39.0,ghcr.io/fhem/fhempy-docker_ddnssde:2,ghcr.io/fhem/fhempy-docker_ddnssde:latest |
| device_replace | ghcr.io/fhem/fhempy-docker_device_replace:2.39.0,ghcr.io/fhem/fhempy-docker_device_replace:v2.39.0,ghcr.io/fhem/fhempy-docker_device_replace:2,ghcr.io/fhem/fhempy-docker_device_replace:latest |
| discover_ble | ghcr.io/fhem/fhempy-docker_discover_ble:2.39.0,ghcr.io/fhem/fhempy-docker_discover_ble:v2.39.0,ghcr.io/fhem/fhempy-docker_discover_ble:2,ghcr.io/fhem/fhempy-docker_discover_ble:latest |
| discover_mdns | ghcr.io/fhem/fhempy-docker_discover_mdns:2.39.0,ghcr.io/fhem/fhempy-docker_discover_mdns:v2.39.0,ghcr.io/fhem/fhempy-docker_discover_mdns:2,ghcr.io/fhem/fhempy-docker_discover_mdns:latest |
| discover_upnp | ghcr.io/fhem/fhempy-docker_discover_upnp:2.39.0,ghcr.io/fhem/fhempy-docker_discover_upnp:v2.39.0,ghcr.io/fhem/fhempy-docker_discover_upnp:2,ghcr.io/fhem/fhempy-docker_discover_upnp:latest |
| dlna_dmr | ghcr.io/fhem/fhempy-docker_dlna_dmr:2.39.0,ghcr.io/fhem/fhempy-docker_dlna_dmr:v2.39.0,ghcr.io/fhem/fhempy-docker_dlna_dmr:2,ghcr.io/fhem/fhempy-docker_dlna_dmr:latest |
| doctor | ghcr.io/fhem/fhempy-docker_doctor:2.39.0,ghcr.io/fhem/fhempy-docker_doctor:v2.39.0,ghcr.io/fhem/fhempy-docker_doctor:2,ghcr.io/fhem/fhempy-docker_doctor:latest |
| doif_editor | ghcr.io/fhem/fhempy-docker_doif_editor:2.39.0,ghcr.io/fhem/fhempy-docker_doif_editor:v2.39.0,ghcr.io/fhem/fhempy-docker_doif_editor:2,ghcr.io/fhem/fhempy-docker_doif_editor:latest |
| energie_gv_at | ghcr.io/fhem/fhempy-docker_energie_gv_at:2.39.0,ghcr.io/fhem/fhempy-docker_energie_gv_at:v2.39.0,ghcr.io/fhem/fhempy-docker_energie_gv_at:2,ghcr.io/fhem/fhempy-docker_energie_gv_at:latest |
| eq3bt | ghcr.io/fhem/fhempy-docker_eq3bt:2.39.0,ghcr.io/fhem/fhempy-docker_eq3bt:v2.39.0,ghcr.io/fhem/fhempy-docker_eq3bt:2,ghcr.io/fhem/fhempy-docker_eq3bt:latest |
| erelax_vaillant | ghcr.io/fhem/fhempy-docker_erelax_vaillant:2.39.0,ghcr.io/fhem/fhempy-docker_erelax_vaillant:v2.39.0,ghcr.io/fhem/fhempy-docker_erelax_vaillant:2,ghcr.io/fhem/fhempy-docker_erelax_vaillant:latest |
| esphome_ble_proxy | ghcr.io/fhem/fhempy-docker_esphome_ble_proxy:2.39.0,ghcr.io/fhem/fhempy-docker_esphome_ble_proxy:v2.39.0,ghcr.io/fhem/fhempy-docker_esphome_ble_proxy:2,ghcr.io/fhem/fhempy-docker_esphome_ble_proxy:latest |
| esphome_device | ghcr.io/fhem/fhempy-docker_esphome_device:2.39.0,ghcr.io/fhem/fhempy-docker_esphome_device:v2.39.0,ghcr.io/fhem/fhempy-docker_esphome_device:2,ghcr.io/fhem/fhempy-docker_esphome_device:latest |
| esphome | ghcr.io/fhem/fhempy-docker_esphome:2.39.0,ghcr.io/fhem/fhempy-docker_esphome:v2.39.0,ghcr.io/fhem/fhempy-docker_esphome:2,ghcr.io/fhem/fhempy-docker_esphome:latest |
| fhem_forum | ghcr.io/fhem/fhempy-docker_fhem_forum:2.39.0,ghcr.io/fhem/fhempy-docker_fhem_forum:v2.39.0,ghcr.io/fhem/fhempy-docker_fhem_forum:2,ghcr.io/fhem/fhempy-docker_fhem_forum:latest |
| fresh_ui | ghcr.io/fhem/fhempy-docker_fresh_ui:2.39.0,ghcr.io/fhem/fhempy-docker_fresh_ui:v2.39.0,ghcr.io/fhem/fhempy-docker_fresh_ui:2,ghcr.io/fhem/fhempy-docker_fresh_ui:latest |
| fusionsolar | ghcr.io/fhem/fhempy-docker_fusionsolar:2.39.0,ghcr.io/fhem/fhempy-docker_fusionsolar:v2.39.0,ghcr.io/fhem/fhempy-docker_fusionsolar:2,ghcr.io/fhem/fhempy-docker_fusionsolar:latest |
| geizhals | ghcr.io/fhem/fhempy-docker_geizhals:2.39.0,ghcr.io/fhem/fhempy-docker_geizhals:v2.39.0,ghcr.io/fhem/fhempy-docker_geizhals:2,ghcr.io/fhem/fhempy-docker_geizhals:latest |
| geosphere | ghcr.io/fhem/fhempy-docker_geosphere:2.39.0,ghcr.io/fhem/fhempy-docker_geosphere:v2.39.0,ghcr.io/fhem/fhempy-docker_geosphere:2,ghcr.io/fhem/fhempy-docker_geosphere:latest |
| getting_started | ghcr.io/fhem/fhempy-docker_getting_started:2.39.0,ghcr.io/fhem/fhempy-docker_getting_started:v2.39.0,ghcr.io/fhem/fhempy-docker_getting_started:2,ghcr.io/fhem/fhempy-docker_getting_started:latest |
| gfprobt | ghcr.io/fhem/fhempy-docker_gfprobt:2.39.0,ghcr.io/fhem/fhempy-docker_gfprobt:v2.39.0,ghcr.io/fhem/fhempy-docker_gfprobt:2,ghcr.io/fhem/fhempy-docker_gfprobt:latest |
| github_backup | ghcr.io/fhem/fhempy-docker_github_backup:2.39.0,ghcr.io/fhem/fhempy-docker_github_backup:v2.39.0,ghcr.io/fhem/fhempy-docker_github_backup:2,ghcr.io/fhem/fhempy-docker_github_backup:latest |
| github_restore | ghcr.io/fhem/fhempy-docker_github_restore:2.39.0,ghcr.io/fhem/fhempy-docker_github_restore:v2.39.0,ghcr.io/fhem/fhempy-docker_github_restore:2,ghcr.io/fhem/fhempy-docker_github_restore:latest |
| goodwe | ghcr.io/fhem/fhempy-docker_goodwe:2.39.0,ghcr.io/fhem/fhempy-docker_goodwe:v2.39.0,ghcr.io/fhem/fhempy-docker_goodwe:2,ghcr.io/fhem/fhempy-docker_goodwe:latest |
| google_translate_tts | ghcr.io/fhem/fhempy-docker_google_translate_tts:2.39.0,ghcr.io/fhem/fhempy-docker_google_translate_tts:v2.39.0,ghcr.io/fhem/fhempy-docker_google_translate_tts:2,ghcr.io/fhem/fhempy-docker_google_translate_tts:latest |
| google_weather | ghcr.io/fhem/fhempy-docker_google_weather:2.39.0,ghcr.io/fhem/fhempy-docker_google_weather:v2.39.0,ghcr.io/fhem/fhempy-docker_google_weather:2,ghcr.io/fhem/fhempy-docker_google_weather:latest |
| googlecast | ghcr.io/fhem/fhempy-docker_googlecast:2.39.0,ghcr.io/fhem/fhempy-docker_googlecast:v2.39.0,ghcr.io/fhem/fhempy-docker_googlecast:2,ghcr.io/fhem/fhempy-docker_googlecast:latest |
| gree_climate | ghcr.io/fhem/fhempy-docker_gree_climate:2.39.0,ghcr.io/fhem/fhempy-docker_gree_climate:v2.39.0,ghcr.io/fhem/fhempy-docker_gree_climate:2,ghcr.io/fhem/fhempy-docker_gree_climate:latest |
| habits | ghcr.io/fhem/fhempy-docker_habits:2.39.0,ghcr.io/fhem/fhempy-docker_habits:v2.39.0,ghcr.io/fhem/fhempy-docker_habits:2,ghcr.io/fhem/fhempy-docker_habits:latest |
| heating_control | ghcr.io/fhem/fhempy-docker_heating_control:2.39.0,ghcr.io/fhem/fhempy-docker_heating_control:v2.39.0,ghcr.io/fhem/fhempy-docker_heating_control:2,ghcr.io/fhem/fhempy-docker_heating_control:latest |
| helloworld | ghcr.io/fhem/fhempy-docker_helloworld:2.39.0,ghcr.io/fhem/fhempy-docker_helloworld:v2.39.0,ghcr.io/fhem/fhempy-docker_helloworld:2,ghcr.io/fhem/fhempy-docker_helloworld:latest |
| home_organizer | ghcr.io/fhem/fhempy-docker_home_organizer:2.39.0,ghcr.io/fhem/fhempy-docker_home_organizer:v2.39.0,ghcr.io/fhem/fhempy-docker_home_organizer:2,ghcr.io/fhem/fhempy-docker_home_organizer:latest |
| homekit | ghcr.io/fhem/fhempy-docker_homekit:2.39.0,ghcr.io/fhem/fhempy-docker_homekit:v2.39.0,ghcr.io/fhem/fhempy-docker_homekit:2,ghcr.io/fhem/fhempy-docker_homekit:latest |
| house_ghost | ghcr.io/fhem/fhempy-docker_house_ghost:2.39.0,ghcr.io/fhem/fhempy-docker_house_ghost:v2.39.0,ghcr.io/fhem/fhempy-docker_house_ghost:2,ghcr.io/fhem/fhempy-docker_house_ghost:latest |
| huawei_modbus | ghcr.io/fhem/fhempy-docker_huawei_modbus:2.39.0,ghcr.io/fhem/fhempy-docker_huawei_modbus:v2.39.0,ghcr.io/fhem/fhempy-docker_huawei_modbus:2,ghcr.io/fhem/fhempy-docker_huawei_modbus:latest |
| ikos | ghcr.io/fhem/fhempy-docker_ikos:2.39.0,ghcr.io/fhem/fhempy-docker_ikos:v2.39.0,ghcr.io/fhem/fhempy-docker_ikos:2,ghcr.io/fhem/fhempy-docker_ikos:latest |
| infrared | ghcr.io/fhem/fhempy-docker_infrared:2.39.0,ghcr.io/fhem/fhempy-docker_infrared:v2.39.0,ghcr.io/fhem/fhempy-docker_infrared:2,ghcr.io/fhem/fhempy-docker_infrared:latest |
| kia_hyundai | ghcr.io/fhem/fhempy-docker_kia_hyundai:2.39.0,ghcr.io/fhem/fhempy-docker_kia_hyundai:v2.39.0,ghcr.io/fhem/fhempy-docker_kia_hyundai:2,ghcr.io/fhem/fhempy-docker_kia_hyundai:latest |
| mantra_ble | ghcr.io/fhem/fhempy-docker_mantra_ble:2.39.0,ghcr.io/fhem/fhempy-docker_mantra_ble:v2.39.0,ghcr.io/fhem/fhempy-docker_mantra_ble:2,ghcr.io/fhem/fhempy-docker_mantra_ble:latest |
| matter_bridge | ghcr.io/fhem/fhempy-docker_matter_bridge:2.39.0,ghcr.io/fhem/fhempy-docker_matter_bridge:v2.39.0,ghcr.io/fhem/fhempy-docker_matter_bridge:2,ghcr.io/fhem/fhempy-docker_matter_bridge:latest |
| matter | ghcr.io/fhem/fhempy-docker_matter:2.39.0,ghcr.io/fhem/fhempy-docker_matter:v2.39.0,ghcr.io/fhem/fhempy-docker_matter:2,ghcr.io/fhem/fhempy-docker_matter:latest |
| mcp_server | ghcr.io/fhem/fhempy-docker_mcp_server:2.39.0,ghcr.io/fhem/fhempy-docker_mcp_server:v2.39.0,ghcr.io/fhem/fhempy-docker_mcp_server:2,ghcr.io/fhem/fhempy-docker_mcp_server:latest |
| meross | ghcr.io/fhem/fhempy-docker_meross:2.39.0,ghcr.io/fhem/fhempy-docker_meross:v2.39.0,ghcr.io/fhem/fhempy-docker_meross:2,ghcr.io/fhem/fhempy-docker_meross:latest |
| miflora | ghcr.io/fhem/fhempy-docker_miflora:2.39.0,ghcr.io/fhem/fhempy-docker_miflora:v2.39.0,ghcr.io/fhem/fhempy-docker_miflora:2,ghcr.io/fhem/fhempy-docker_miflora:latest |
| miio | ghcr.io/fhem/fhempy-docker_miio:2.39.0,ghcr.io/fhem/fhempy-docker_miio:v2.39.0,ghcr.io/fhem/fhempy-docker_miio:2,ghcr.io/fhem/fhempy-docker_miio:latest |
| miscale | ghcr.io/fhem/fhempy-docker_miscale:2.39.0,ghcr.io/fhem/fhempy-docker_miscale:v2.39.0,ghcr.io/fhem/fhempy-docker_miscale:2,ghcr.io/fhem/fhempy-docker_miscale:latest |
| mitemp2 | ghcr.io/fhem/fhempy-docker_mitemp2:2.39.0,ghcr.io/fhem/fhempy-docker_mitemp2:v2.39.0,ghcr.io/fhem/fhempy-docker_mitemp2:2,ghcr.io/fhem/fhempy-docker_mitemp2:latest |
| mitemp | ghcr.io/fhem/fhempy-docker_mitemp:2.39.0,ghcr.io/fhem/fhempy-docker_mitemp:v2.39.0,ghcr.io/fhem/fhempy-docker_mitemp:2,ghcr.io/fhem/fhempy-docker_mitemp:latest |
| mqtt_ha_discovery | ghcr.io/fhem/fhempy-docker_mqtt_ha_discovery:2.39.0,ghcr.io/fhem/fhempy-docker_mqtt_ha_discovery:v2.39.0,ghcr.io/fhem/fhempy-docker_mqtt_ha_discovery:2,ghcr.io/fhem/fhempy-docker_mqtt_ha_discovery:latest |
| nefit | ghcr.io/fhem/fhempy-docker_nefit:2.39.0,ghcr.io/fhem/fhempy-docker_nefit:v2.39.0,ghcr.io/fhem/fhempy-docker_nefit:2,ghcr.io/fhem/fhempy-docker_nefit:latest |
| nespresso_ble | ghcr.io/fhem/fhempy-docker_nespresso_ble:2.39.0,ghcr.io/fhem/fhempy-docker_nespresso_ble:v2.39.0,ghcr.io/fhem/fhempy-docker_nespresso_ble:2,ghcr.io/fhem/fhempy-docker_nespresso_ble:latest |
| netzburgenland_smartmeter | ghcr.io/fhem/fhempy-docker_netzburgenland_smartmeter:2.39.0,ghcr.io/fhem/fhempy-docker_netzburgenland_smartmeter:v2.39.0,ghcr.io/fhem/fhempy-docker_netzburgenland_smartmeter:2,ghcr.io/fhem/fhempy-docker_netzburgenland_smartmeter:latest |
| notifications | ghcr.io/fhem/fhempy-docker_notifications:2.39.0,ghcr.io/fhem/fhempy-docker_notifications:v2.39.0,ghcr.io/fhem/fhempy-docker_notifications:2,ghcr.io/fhem/fhempy-docker_notifications:latest |
| openmeteo_weather | ghcr.io/fhem/fhempy-docker_openmeteo_weather:2.39.0,ghcr.io/fhem/fhempy-docker_openmeteo_weather:v2.39.0,ghcr.io/fhem/fhempy-docker_openmeteo_weather:2,ghcr.io/fhem/fhempy-docker_openmeteo_weather:latest |
| openwrt | ghcr.io/fhem/fhempy-docker_openwrt:2.39.0,ghcr.io/fhem/fhempy-docker_openwrt:v2.39.0,ghcr.io/fhem/fhempy-docker_openwrt:2,ghcr.io/fhem/fhempy-docker_openwrt:latest |
| oralb | ghcr.io/fhem/fhempy-docker_oralb:2.39.0,ghcr.io/fhem/fhempy-docker_oralb:v2.39.0,ghcr.io/fhem/fhempy-docker_oralb:2,ghcr.io/fhem/fhempy-docker_oralb:latest |
| piclock | ghcr.io/fhem/fhempy-docker_piclock:2.39.0,ghcr.io/fhem/fhempy-docker_piclock:v2.39.0,ghcr.io/fhem/fhempy-docker_piclock:2,ghcr.io/fhem/fhempy-docker_piclock:latest |
| piper | ghcr.io/fhem/fhempy-docker_piper:2.39.0,ghcr.io/fhem/fhempy-docker_piper:v2.39.0,ghcr.io/fhem/fhempy-docker_piper:2,ghcr.io/fhem/fhempy-docker_piper:latest |
| prusalink | ghcr.io/fhem/fhempy-docker_prusalink:2.39.0,ghcr.io/fhem/fhempy-docker_prusalink:v2.39.0,ghcr.io/fhem/fhempy-docker_prusalink:2,ghcr.io/fhem/fhempy-docker_prusalink:latest |
| push | ghcr.io/fhem/fhempy-docker_push:2.39.0,ghcr.io/fhem/fhempy-docker_push:v2.39.0,ghcr.io/fhem/fhempy-docker_push:2,ghcr.io/fhem/fhempy-docker_push:latest |
| pyit600 | ghcr.io/fhem/fhempy-docker_pyit600:2.39.0,ghcr.io/fhem/fhempy-docker_pyit600:v2.39.0,ghcr.io/fhem/fhempy-docker_pyit600:2,ghcr.io/fhem/fhempy-docker_pyit600:latest |
| rct_power | ghcr.io/fhem/fhempy-docker_rct_power:2.39.0,ghcr.io/fhem/fhempy-docker_rct_power:v2.39.0,ghcr.io/fhem/fhempy-docker_rct_power:2,ghcr.io/fhem/fhempy-docker_rct_power:latest |
| remote_access | ghcr.io/fhem/fhempy-docker_remote_access:2.39.0,ghcr.io/fhem/fhempy-docker_remote_access:v2.39.0,ghcr.io/fhem/fhempy-docker_remote_access:2,ghcr.io/fhem/fhempy-docker_remote_access:latest |
| ring | ghcr.io/fhem/fhempy-docker_ring:2.39.0,ghcr.io/fhem/fhempy-docker_ring:v2.39.0,ghcr.io/fhem/fhempy-docker_ring:2,ghcr.io/fhem/fhempy-docker_ring:latest |
| scooter | ghcr.io/fhem/fhempy-docker_scooter:2.39.0,ghcr.io/fhem/fhempy-docker_scooter:v2.39.0,ghcr.io/fhem/fhempy-docker_scooter:2,ghcr.io/fhem/fhempy-docker_scooter:latest |
| search | ghcr.io/fhem/fhempy-docker_search:2.39.0,ghcr.io/fhem/fhempy-docker_search:v2.39.0,ghcr.io/fhem/fhempy-docker_search:2,ghcr.io/fhem/fhempy-docker_search:latest |
| seatconnect | ghcr.io/fhem/fhempy-docker_seatconnect:2.39.0,ghcr.io/fhem/fhempy-docker_seatconnect:v2.39.0,ghcr.io/fhem/fhempy-docker_seatconnect:2,ghcr.io/fhem/fhempy-docker_seatconnect:latest |
| skoda_api | ghcr.io/fhem/fhempy-docker_skoda_api:2.39.0,ghcr.io/fhem/fhempy-docker_skoda_api:v2.39.0,ghcr.io/fhem/fhempy-docker_skoda_api:2,ghcr.io/fhem/fhempy-docker_skoda_api:latest |
| skodaconnect | ghcr.io/fhem/fhempy-docker_skodaconnect:2.39.0,ghcr.io/fhem/fhempy-docker_skodaconnect:v2.39.0,ghcr.io/fhem/fhempy-docker_skodaconnect:2,ghcr.io/fhem/fhempy-docker_skodaconnect:latest |
| smlight_ble_proxy | ghcr.io/fhem/fhempy-docker_smlight_ble_proxy:2.39.0,ghcr.io/fhem/fhempy-docker_smlight_ble_proxy:v2.39.0,ghcr.io/fhem/fhempy-docker_smlight_ble_proxy:2,ghcr.io/fhem/fhempy-docker_smlight_ble_proxy:latest |
| spotify | ghcr.io/fhem/fhempy-docker_spotify:2.39.0,ghcr.io/fhem/fhempy-docker_spotify:v2.39.0,ghcr.io/fhem/fhempy-docker_spotify:2,ghcr.io/fhem/fhempy-docker_spotify:latest |
| system_monitor | ghcr.io/fhem/fhempy-docker_system_monitor:2.39.0,ghcr.io/fhem/fhempy-docker_system_monitor:v2.39.0,ghcr.io/fhem/fhempy-docker_system_monitor:2,ghcr.io/fhem/fhempy-docker_system_monitor:latest |
| system_update | ghcr.io/fhem/fhempy-docker_system_update:2.39.0,ghcr.io/fhem/fhempy-docker_system_update:v2.39.0,ghcr.io/fhem/fhempy-docker_system_update:2,ghcr.io/fhem/fhempy-docker_system_update:latest |
| tibber | ghcr.io/fhem/fhempy-docker_tibber:2.39.0,ghcr.io/fhem/fhempy-docker_tibber:v2.39.0,ghcr.io/fhem/fhempy-docker_tibber:2,ghcr.io/fhem/fhempy-docker_tibber:latest |
| timeline | ghcr.io/fhem/fhempy-docker_timeline:2.39.0,ghcr.io/fhem/fhempy-docker_timeline:v2.39.0,ghcr.io/fhem/fhempy-docker_timeline:2,ghcr.io/fhem/fhempy-docker_timeline:latest |
| tuya_cloud | ghcr.io/fhem/fhempy-docker_tuya_cloud:2.39.0,ghcr.io/fhem/fhempy-docker_tuya_cloud:v2.39.0,ghcr.io/fhem/fhempy-docker_tuya_cloud:2,ghcr.io/fhem/fhempy-docker_tuya_cloud:latest |
| tuya | ghcr.io/fhem/fhempy-docker_tuya:2.39.0,ghcr.io/fhem/fhempy-docker_tuya:v2.39.0,ghcr.io/fhem/fhempy-docker_tuya:2,ghcr.io/fhem/fhempy-docker_tuya:latest |
| tuya_smartlife | ghcr.io/fhem/fhempy-docker_tuya_smartlife:2.39.0,ghcr.io/fhem/fhempy-docker_tuya_smartlife:v2.39.0,ghcr.io/fhem/fhempy-docker_tuya_smartlife:2,ghcr.io/fhem/fhempy-docker_tuya_smartlife:latest |
| update_guard | ghcr.io/fhem/fhempy-docker_update_guard:2.39.0,ghcr.io/fhem/fhempy-docker_update_guard:v2.39.0,ghcr.io/fhem/fhempy-docker_update_guard:2,ghcr.io/fhem/fhempy-docker_update_guard:latest |
| ventilation | ghcr.io/fhem/fhempy-docker_ventilation:2.39.0,ghcr.io/fhem/fhempy-docker_ventilation:v2.39.0,ghcr.io/fhem/fhempy-docker_ventilation:2,ghcr.io/fhem/fhempy-docker_ventilation:latest |
| voice_assistant | ghcr.io/fhem/fhempy-docker_voice_assistant:2.39.0,ghcr.io/fhem/fhempy-docker_voice_assistant:v2.39.0,ghcr.io/fhem/fhempy-docker_voice_assistant:2,ghcr.io/fhem/fhempy-docker_voice_assistant:latest |
| volvo | ghcr.io/fhem/fhempy-docker_volvo:2.39.0,ghcr.io/fhem/fhempy-docker_volvo:v2.39.0,ghcr.io/fhem/fhempy-docker_volvo:2,ghcr.io/fhem/fhempy-docker_volvo:latest |
| volvo_software_update | ghcr.io/fhem/fhempy-docker_volvo_software_update:2.39.0,ghcr.io/fhem/fhempy-docker_volvo_software_update:v2.39.0,ghcr.io/fhem/fhempy-docker_volvo_software_update:2,ghcr.io/fhem/fhempy-docker_volvo_software_update:latest |
| warema | ghcr.io/fhem/fhempy-docker_warema:2.39.0,ghcr.io/fhem/fhempy-docker_warema:v2.39.0,ghcr.io/fhem/fhempy-docker_warema:2,ghcr.io/fhem/fhempy-docker_warema:latest |
| websitetests | ghcr.io/fhem/fhempy-docker_websitetests:2.39.0,ghcr.io/fhem/fhempy-docker_websitetests:v2.39.0,ghcr.io/fhem/fhempy-docker_websitetests:2,ghcr.io/fhem/fhempy-docker_websitetests:latest |
| wienerlinien | ghcr.io/fhem/fhempy-docker_wienerlinien:2.39.0,ghcr.io/fhem/fhempy-docker_wienerlinien:v2.39.0,ghcr.io/fhem/fhempy-docker_wienerlinien:2,ghcr.io/fhem/fhempy-docker_wienerlinien:latest |
| wienernetze_smartmeter | ghcr.io/fhem/fhempy-docker_wienernetze_smartmeter:2.39.0,ghcr.io/fhem/fhempy-docker_wienernetze_smartmeter:v2.39.0,ghcr.io/fhem/fhempy-docker_wienernetze_smartmeter:2,ghcr.io/fhem/fhempy-docker_wienernetze_smartmeter:latest |
| wireguard/qr | ghcr.io/fhem/fhempy-docker_wireguard-qr:2.39.0,ghcr.io/fhem/fhempy-docker_wireguard-qr:v2.39.0,ghcr.io/fhem/fhempy-docker_wireguard-qr:2,ghcr.io/fhem/fhempy-docker_wireguard-qr:latest |
| wireguard_client | ghcr.io/fhem/fhempy-docker_wireguard_client:2.39.0,ghcr.io/fhem/fhempy-docker_wireguard_client:v2.39.0,ghcr.io/fhem/fhempy-docker_wireguard_client:2,ghcr.io/fhem/fhempy-docker_wireguard_client:latest |
| wireguard | ghcr.io/fhem/fhempy-docker_wireguard:2.39.0,ghcr.io/fhem/fhempy-docker_wireguard:v2.39.0,ghcr.io/fhem/fhempy-docker_wireguard:2,ghcr.io/fhem/fhempy-docker_wireguard:latest |
| xiaomi_gateway3_device | ghcr.io/fhem/fhempy-docker_xiaomi_gateway3_device:2.39.0,ghcr.io/fhem/fhempy-docker_xiaomi_gateway3_device:v2.39.0,ghcr.io/fhem/fhempy-docker_xiaomi_gateway3_device:2,ghcr.io/fhem/fhempy-docker_xiaomi_gateway3_device:latest |
| xiaomi_gateway3 | ghcr.io/fhem/fhempy-docker_xiaomi_gateway3:2.39.0,ghcr.io/fhem/fhempy-docker_xiaomi_gateway3:v2.39.0,ghcr.io/fhem/fhempy-docker_xiaomi_gateway3:2,ghcr.io/fhem/fhempy-docker_xiaomi_gateway3:latest |
| xiaomi_tokens | ghcr.io/fhem/fhempy-docker_xiaomi_tokens:2.39.0,ghcr.io/fhem/fhempy-docker_xiaomi_tokens:v2.39.0,ghcr.io/fhem/fhempy-docker_xiaomi_tokens:2,ghcr.io/fhem/fhempy-docker_xiaomi_tokens:latest |
| zappi | ghcr.io/fhem/fhempy-docker_zappi:2.39.0,ghcr.io/fhem/fhempy-docker_zappi:v2.39.0,ghcr.io/fhem/fhempy-docker_zappi:2,ghcr.io/fhem/fhempy-docker_zappi:latest |
| zigbee2mqtt | ghcr.io/fhem/fhempy-docker_zigbee2mqtt:2.39.0,ghcr.io/fhem/fhempy-docker_zigbee2mqtt:v2.39.0,ghcr.io/fhem/fhempy-docker_zigbee2mqtt:2,ghcr.io/fhem/fhempy-docker_zigbee2mqtt:latest |
