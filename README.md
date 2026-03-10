# Home Router Docker Stack

Infraestructura de red doméstica basada en Docker que actúa como:

- router principal de la LAN
- gateway de Internet
- gateway de múltiples VPN (OpenVPN + WireGuard)
- servidor DHCP y DNS con Pi-hole
- servicios auxiliares de homelab (Portainer, CUPS, DDNS y opcionalmente MSSQL)

Este stack permite que **toda la red doméstica use VPNs y tenga control de acceso por dispositivo** sin instalar software adicional en cada equipo.

## Arquitectura

Internet  
│  
ISP Router / Modem  
│  
Docker Host (Router principal)  
├── Pi-hole (DNS + DHCP)  
├── vpn-policy-router (iptables + routing)  
├── OpenVPN A (tun-a)  
├── OpenVPN B (tun-b)  
├── WireGuard Server  
├── Cloudflare DDNS  
├── Portainer  
├── CUPS  
└── MSSQL (opcional)  
│  
Switch / LAN  
│  
TP-Link Deco en modo Access Point  
│  
Dispositivos de la red

## Requisitos

Host Linux con:

- Docker Engine
- Docker Compose plugin (`docker compose`)

Recomendado:

- Ubuntu Server o Debian
- IP fija en la LAN para el host router
- UPS si el host va a ser el gateway principal

## Estructura sugerida para migración

```text
/docker
├── docker-compose.yml
├── .env
├── OpenVPN
│   ├── a
│   │   └── client.ovpn
│   └── b
│       └── client.ovpn
├── WireGuard
├── Pi-Hole
│   ├── data
│   └── dnsmasq.d
├── Portainer
├── CUPS
└── MsSQL
```

## Variables importantes del archivo `.env`

Ejemplo mínimo:

```env
#common-service
DEFAULT_PASS=mi-clave
DEFAULT_PATH=/docker
PUID=1000
PGID=1000
TZ=America/Argentina/Buenos_Aires

# Red LAN del host Docker
HOST_LAN_IP=192.168.0.2
LAN_GW=192.168.0.1
LAN_IFACE=enp1s0
LAN_SUBNET=192.168.0.0/24

# DHCP de Pi-hole
PIHOLE_DHCP_START=192.168.0.151
PIHOLE_DHCP_END=192.168.0.200

# Cloudflare
DOMAIN=mi-dominio.com
SUBDOMAIN=mi-subdominio
TOKEN_CLOUDFLARE_DDNS=mi-token

# WireGuard
WG_SERVER_PORT=51820
WG_PEERS=5
WG_SUBNET_BASE=10.13.13.0
WG_SUBNET_CIDR=10.13.13.0/24
WG_ALLOWEDIPS=192.168.0.0/24,10.13.13.0/24,172.32.0.0/16,172.31.0.0/16

# OpenVPN remotas
OVPN_A_REMOTE_SUBNET=172.32.0.0/16
OVPN_B_REMOTE_SUBNET=172.31.0.0/16
```

## Instalación

### 1. Crear la estructura

Crear `/docker` y las carpetas persistentes.

### 2. Copiar archivos

Copiar al host:

- `docker-compose.yml`
- `.env`
- carpetas `OpenVPN/`, `WireGuard/`, `Pi-Hole/`

### 3. Validar el compose

```bash
docker compose config
```

### 4. Levantar el stack

```bash
docker compose up -d
```

## Verificación

### Contenedores

```bash
docker ps
```

### Rutas cargadas en el host

```bash
ip route
```

Debe incluir algo como:

```text
172.32.0.0/16 dev tun-a
172.31.0.0/16 dev tun-b
```

### Reglas NAT

```bash
iptables -t nat -S
```

### Reglas FORWARD

```bash
iptables -S FORWARD
```

### Gateway entregado a clientes

En un cliente de la LAN, el gateway debería ser `HOST_LAN_IP`.

## Operación diaria

### Ver logs del router

```bash
docker logs vpn-policy-router
```

### Ver logs de WireGuard

```bash
docker logs wireguard
```

### Ver logs de Pi-hole

```bash
docker logs pi-hole
```

## Buenas prácticas

- usar reservas DHCP para clientes sensibles
- mantener los Deco en modo Access Point para evitar doble NAT
- backup periódico de `${DEFAULT_PATH}`
- guardar una copia del `.env` fuera del host
- exportar reglas cuando el stack esté estable:

```bash
iptables-save > /docker/router-backup.rules
```

## Notas de diseño

- `pi-hole`, `wireguard`, `ovpn-a`, `ovpn-b` y `vpn-policy-router` usan `network_mode: host` porque forman parte del plano de red
- `cloudflare-ddns`, `cups`, `portainer` y `mssql` van en bridge y no necesitan IP fija para funcionar
- se evitó IPAM custom y `ipv4_address` para facilitar migración entre equipos

## Posibles mejoras

- separar servicios auxiliares del stack de routing en dos compose distintos
- construir una imagen propia para OpenVPN y policy router para no instalar paquetes en cada arranque
- agregar healthchecks más específicos
- agregar backup automático de configuraciones
- sumar VLAN para IoT / invitados

## Licencia

Uso personal / homelab.
