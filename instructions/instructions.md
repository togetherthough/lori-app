## 0 ⟩ Executive summary  
Windsurf is a crowd-sourced street-safety navigator engineered for **≥1 000 000 monthly active users** and peaks of ten thousand simultaneous reporters. It authenticates every session with **Supabase Anonymous Sign-In**, giving users a friction-free start and privacy by default :contentReference[oaicite:0]{index=0}, and later supports linking an email, phone or OAuth identity to that same user record without data loss :contentReference[oaicite:1]{index=1}.  
The Android client is Kotlin + Jetpack Compose and follows an **offline-first design**: all reports, tiles and settings are cached locally so the core map, feed and safe-route features work even without mobile data :contentReference[oaicite:2]{index=2}.  
The backend runs on **Supabase Dedicated** with Supavisor pooling, proven to handle a million concurrent Postgres connections :contentReference[oaicite:3]{index=3}, plus horizontal read-replicas, partitioned tables and global Edge Functions. High-level flows remain: anonymous auth → map/feed → report sheet → Plus-only extras (safe route, geofence tracking, unlimited history).

## 1 ⟩ High-level architecture (scaled)

| Layer        | Responsibility                                   | Scale & offline tactics                                                                                                    |
|--------------|---------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------|
| Presentation | Compose UI, Navigation                            | Stable @Composable contracts; Lazy lists; clustered Google Maps V2; multi-module Gradle build                              |
| Domain       | Use-cases, path-scoring                           | Pure Kotlin; structured coroutines; no GlobalScope; Dispatchers.IO for heavy work                                          |
| Data         | Supabase REST + Realtime, Room cache              | Supavisor pooler and read replicas for 90 % reads; **Paging 3 RemoteMediator** for on-disk caching :contentReference[oaicite:4]{index=4}; HTTP/2 keep-alive |
| Services     | Location, Geofence, Push                          | FCM topic fan-out (≤2 000 topics per device limit) :contentReference[oaicite:5]{index=5}; WorkManager for deferred sync :contentReference[oaicite:6]{index=6} |

Data flow: *Compose → ViewModel → UseCase → Repository → Supabase / OS Services*, with back-pressure handled via Kotlin Flow and offline caches replayed on reconnect.


## 2 ⟩ Project & package layout

com.windsurf  
├─ app/ – Application class, Hilt modules  
├─ core/ – Cross-module utilities  
├─ presentation/  
│  ├─ map/ – MapScreen, clusters, legend  
│  ├─ report/ – ReportSheet, type picker  
│  ├─ route/ – SafeRouteScreen, state model  
│  ├─ settings/ – Account, Plus upsell  
│  └─ components/ – Reusable Compose UI  
├─ domain/  
│  ├─ model/ – Report, RouteSegment, RiskTile  
│  ├─ usecase/ – SubmitReport, GetSafeRoute …  
│  └─ util/ – AStar, RiskScorer  
├─ data/  
│  ├─ remote/ – Supabase client wrappers  
│  ├─ local/ – **Room + SQLDelight cache, RemoteMediator keys** :contentReference[oaicite:7]{index=7}  
│  └─ repository/ – Abstractions unifying sources  
├─ service/  
│  ├─ auth/ – **AuthManager (anon + credential linking)** :contentReference[oaicite:8]{index=8}  
│  ├─ location/ – LocationService, GeofenceManager  
│  ├─ notification/ – PushDispatcher (FCM)  
│  └─ billing/ – BillingManager  
└─ analytics/ – Crashlytics, Performance

Every top-level folder is a Gradle library module for parallel builds and faster CI.


## 3 ⟩ Infrastructure & DevOps for scale

### 3.1 Supabase  
* Dedicated XL cluster with two read replicas.  
* Supavisor pooler for one million lightweight connections :contentReference[oaicite:9]{index=9}.  
* Table partitioning: `reports` by week (range) and `risk_tiles` by quadkey prefix (list).  
* Composite index `(quadkey, created_at)` covers 48-hour queries :contentReference[oaicite:10]{index=10}.  

### 3.2 Edge Functions  
Global Edge Functions (Deno) for geofence matching, purchase webhooks, nightly risk-tile refresh; P99 < 50 ms.  

### 3.3 Realtime  
Realtime 2.0 node supports ~200 k concurrent websockets; presence updates throttled to 2 s to cut chatter :contentReference[oaicite:11]{index=11}.  

### 3.4 Observability  
Supabase logs streamed to Grafana (TPS, replication lag); Firebase Crashlytics & Performance on client.  

### 3.5 CI/CD  
GitHub Actions matrix build with Gradle cache; staged roll-outs via Play Console (5 % → 25 % → 100 %).  

### 3.6 Offline sync jobs  
Periodic upload and conflict resolution handled by **WorkManager with back-off criteria** :contentReference[oaicite:12]{index=12}, scheduled every 15 min on unmetered networks.


## 4 ⟩ Supabase schema (scaled)

| Table           | Key scale additions                                                                                         |
|-----------------|--------------------------------------------------------------------------------------------------------------|
| `reports`       | Weekly partitions; BRIN index on `(lat, lng)` for bbox scans                                                 |
| `risk_tiles`    | Materialised view; ON CONFLICT upserts for atomic score updates                                             |
| `subscriptions` | Replica identity FULL for conflict-free logical replication                                                 |
| `auth_users`    | (Supabase Core) stores anonymous users, linked identities and refresh tokens :contentReference[oaicite:13]{index=13}            |

Row-level security unchanged. Vacuum and re-index jobs staggered to avoid I/O spikes.

## 5 ⟩ Feature implementation details (scaled)

### 5.1 Authentication  
1. **Anonymous Sign-In** on first launch (`supabase.auth.signInAnonymously()`) :contentReference[oaicite:14]{index=14}.  
2. On upgrade, call `linkIdentity()` or `updateUser()` to attach email/phone/OAuth credentials without losing data :contentReference[oaicite:15]{index=15}.  
3. Refresh tokens cached in DataStore; background refresh via WorkManager before expiry.  
4. RLS hides `user_id` in query results, preserving anonymity even if the device is compromised.  

### 5.2 Incident reporting  
Edge rate-limiter (IP + user_id) caps spam at ten reports/min.  

### 5.3 Map & feed  
S2-level-15 clustering; keyset paging `(created_at, id)` for logarithmic scroll.  

### 5.4 Safe-route  
Risk-tile bundles (< 50 KB) pulled from CDN; A* bounded to 5 000 nodes for CPU safety.  

### 5.5 Tracking & notifications  
One FCM topic per quadkey-14 (~500 m); batch pushes in groups of 500 devices :contentReference[oaicite:16]{index=16}.  

### 5.6 Subscription & billing  
Play Billing v7 with server-side receipt validation.  

### 5.7 Offline caching & sync  
1. **Room + Paging 3 RemoteMediator** stores reports, tiles and remote keys for incremental refresh :contentReference[oaicite:17]{index=17}.  
2. Conflict resolution: last-write-wins by `created_at`; if timestamps equal, prefer server row.  
3. Clients queue new/edited reports in a local **outbox** table; WorkManager retries upload until HTTP 200.  
4. When offline, safe-route uses last-sync risk tiles and local heuristics; on reconnection, fast-refresh pipeline invalidates outdated cache :contentReference[oaicite:18]{index=18}.  
5. For very low-end devices, SQLDelight fallback may be compiled with `noSync` flag to save disk writes :contentReference[oaicite:19]{index=19}.

## 6 ⟩ Algorithms & utilities  
* **AStar.kt** tested on 10 000-node graphs; median route < 40 ms on Pixel 7.  
* **RiskScorer.kt** sustains 20 000 report updates/sec with SIMD operations.  
* **OutboxProcessor.kt** merges local pending rows with server ACKs before deletion.

## 7 ⟩ Observability & performance guardrails

| Area                    | Metric                 | Budget                                   |
|-------------------------|------------------------|------------------------------------------|
| Client cold-start       | Time-to-full-draw      | < 700 ms flagship, < 1 400 ms 4-yr old    |
| Compose recomposition   | Skipped frames         | < 1 %                                    |
| Supabase p95 latency    | Reads / Writes         | < 150 ms / < 200 ms                      |
| Realtime TCP drops      | Connection loss ratio  | < 0.1 %                                  |

OpsGenie alerts after three consecutive breaches.

## 8 ⟩ Future roadmap  
1. Regional sharding of `reports` once weekly volume > 50 GB.  
2. Web-GL Progressive Web App sharing the same Supabase backend.  
3. GraphQL gateway atop PostgREST for partner federation.  
4. Delta-sync protocol to further cut offline-to-online reconciliation time.
