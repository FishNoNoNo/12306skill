# 12306 API Reference

Quick reference of the 12306 endpoints used by `train_helper`.

> Full documentation: [../train_helper/api.md](../train_helper/api.md)
> Postman collection: [../train_helper/12306.postman_collection.json](../train_helper/12306.postman_collection.json)

## Base URL

```
https://kyfw.12306.cn
```

## Authentication Flow

| Step | Endpoint | Method | Purpose |
|------|----------|--------|---------|
| 1 | `/passport/captcha/captcha-image64` | GET | Get CAPTCHA (if needed) |
| 2 | `/passport/web/create-qr64` | POST | Generate QR code for login |
| 3 | `/passport/web/checkqr` | POST | Poll QR code scan status |
| 4 | `/passport/web/auth/uamtk-static` | POST | Get uamtk token |
| 5 | `/otn/uamauthclient` | POST | Final auth handshake |

## Ticket Query

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/otn/leftTicket/queryG` | GET | Search for available tickets |

**Key parameters:**
- `leftTicketDTO.train_date` — Date (YYYY-MM-DD)
- `leftTicketDTO.from_station` — 3-letter departure station code
- `leftTicketDTO.to_station` — 3-letter arrival station code
- `purpose_codes` — `ADULT` or `0X00` (student)

## Order Flow

| Step | Endpoint | Method | Purpose |
|------|----------|--------|---------|
| 1 | `/otn/leftTicket/submitOrderRequest` | POST | Submit order request |
| 2 | `/otn/confirmPassenger/initDc` | POST | Initialize order context |
| 3 | `/otn/confirmPassenger/checkOrderInfo` | POST | Validate passenger info |
| 4 | `/otn/confirmPassenger/getQueueCount` | POST | Get queue position |
| 5 | `/otn/confirmPassenger/confirmSingleForQueue` | POST | Confirm queue entry |
| 6 | `/otn/confirmPassenger/queryOrderWaitTime` | GET | Poll for order result |

## Passenger Management

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/otn/passengers/query` | POST | List saved passengers |

## Station Database

Station codes are 3-letter uppercase strings:
- 北京 = BJP (Beijing)
- 北京南 = VNP (Beijing South)
- 上海 = SHH (Shanghai)
- 上海虹桥 = AOH (Shanghai Hongqiao)
- 广州 = GZQ (Guangzhou)
- 广州南 = GZN (Guangzhou South)

The full station database is embedded in `train_helper/src/data/station.ts`.
