# Silence TURN Server

TURN (Traversal Using Relays around NAT) server for Silence P2P messaging.

## What is TURN?

TURN servers help establish P2P connections when direct connectivity isn't possible due to NAT/firewall restrictions. The server relays traffic between peers as a fallback.

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         Internet                                 │
│                                                                  │
│   ┌─────────┐                              ┌─────────┐          │
│   │ Client A│                              │ Client B│          │
│   │  (NAT)  │                              │  (NAT)  │          │
│   └────┬────┘                              └────┬────┘          │
│        │                                        │               │
│        │    1. Try Direct (P2P)                │               │
│        ├────────────────────────────────────────┤               │
│        │         (may fail due to NAT)         │               │
│        │                                        │               │
│        │    2. Fallback to TURN                │               │
│        │         ┌─────────────┐               │               │
│        └────────►│ TURN Server │◄──────────────┘               │
│                  │  (coturn)   │                                │
│                  │             │                                │
│                  │ Relay Mode  │                                │
│                  └─────────────┘                                │
└─────────────────────────────────────────────────────────────────┘
```

## Ports

| Port | Protocol | Purpose |
|------|----------|---------|
| 3478 | TCP/UDP | STUN/TURN |
| 5349 | TCP/UDP | STUN/TURN over TLS |
| 49152-49252 | UDP | Media relay |

## Configuration

### Environment Variables

- `EXTERNAL_IP`: Public IP address of the server

### Credentials

For development/testing:
- **Username**: `silence`
- **Password**: `SilenceTurnSecret2024!`
- **Static Auth Secret**: `SilenceStaticAuthSecret2024!`

⚠️ **Change these in production!**

## Deployment

### Via GitHub Actions

Push to `main` branch triggers automatic deployment.

### Manual Deployment

```bash
# On EC2 instance
git clone https://github.com/IsmailKharoub/silence-turn.git
cd silence-turn

# Get external IP
export EXTERNAL_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)

# Build and run
docker build -t silence-turn .
docker run -d \
  --name silence-turn \
  --restart always \
  --network host \
  -e EXTERNAL_IP=$EXTERNAL_IP \
  silence-turn
```

## Client Usage

### ICE Configuration

```javascript
const iceServers = [
  // STUN server (free, for direct connectivity check)
  { urls: 'stun:stun.l.google.com:19302' },
  
  // TURN server (fallback relay)
  {
    urls: [
      'turn:turn.silence.kharoub.co:3478',
      'turn:turn.silence.kharoub.co:3478?transport=tcp',
    ],
    username: 'silence',
    credential: 'SilenceTurnSecret2024!'
  }
];
```

### Using TURN REST API

For dynamic credentials using the static auth secret:

```javascript
function getTurnCredentials(username) {
  const timestamp = Math.floor(Date.now() / 1000) + 86400; // 24h validity
  const turnUsername = `${timestamp}:${username}`;
  
  // Generate HMAC-SHA1 of username with static auth secret
  const credential = hmacSha1(turnUsername, 'SilenceStaticAuthSecret2024!');
  
  return {
    username: turnUsername,
    credential: credential
  };
}
```

## Testing

### Test STUN connectivity

```bash
# Using turnutils_uclient (part of coturn)
turnutils_uclient -t -p 3478 turn.silence.kharoub.co

# Using webrtc-cli
npx webrtc-cli stun turn.silence.kharoub.co:3478
```

### Test TURN relay

```bash
# TCP
turnutils_uclient -T -p 3478 -u silence -w SilenceTurnSecret2024! turn.silence.kharoub.co

# UDP
turnutils_uclient -t -p 3478 -u silence -w SilenceTurnSecret2024! turn.silence.kharoub.co
```

## Security

- Enable TLS with valid certificates
- Use dynamic credentials via TURN REST API
- Restrict relay ports to minimum needed
- Monitor for abuse (bandwidth, connection count)
- Rotate auth secrets regularly

## Monitoring

Check server status:

```bash
# Docker logs
docker logs silence-turn

# Connection count
ss -tun | grep 3478 | wc -l

# Bandwidth monitoring
iftop -i eth0 -f "port 3478"
```

