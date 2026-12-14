## Current Release
### 0.245.0
**Release Date:** Fri Nov 20 14:58:29 UTC 2026
* Feat - Provision Kubernetes-only customer starter alerts under Customer Alerts (k8s), plus Helm SMTP/webhook contact points, secret file mounts, and an optional egress NetworkPolicy.
* Fix - Reconcile notification-policy references before deleteContactPoints, emit deleteRules when Kubernetes starter alerts are disabled, pin grafana 472:472, and restage $__file secrets before gosu.
* Fix - Migrate existing Grafana volume ownership to 472:472 without recursive chown, and allow RFC1918 corporate proxy egress from the optional NetworkPolicy.
* Fix - Allow no-DNS OAuth discovery (2443) and Zitadel auth (`clusterIPPortZitadelAuth`) through the optional egress NetworkPolicy, including same-namespace nginx discovery.
* Fix - Atomically replace staged `$__file` secrets on non-root restarts, and allow custom SMTP/webhook ports through the optional egress NetworkPolicy (plus `alertingEgress`).
* Fix - Upgrade Grafana OSS from 12.1.0 to 12.1.1 so Unified Alerting child-policy Contact point dropdowns populate.
* Fix - File-provision a default notification policy whose receiver is `pca-customer-email` (or webhook) so Grafana's built-in `grafana-default-email` / `<example@email.com>` is not the live default.
* Fix - Always optionally mount `grafana-security-secret-key` and drop `$__file` expanders when the Secret is missing so Grafana does not CrashLoop on `security.secret_key`.
* Fix - Mount `grafana-alerting-provisioning` as a directory at `/var/run/grafana-alerting-provisioning` (no ConfigMap subPath onto `/tmp/provisioning/alerting`) and copy CPs/policies onto Grafana's provisioning dest, following ConfigMap `..data` symlinks.
## Previous Releases
* Feat - Add Grafana Generic OAuth with PKCE, deployment-derived endpoints and discovery organization, authenticated UserInfo identity lookup, bounded public-client-ID discovery from Skylight-AAA, and upstream session termination on logout for Zitadel SSO.
* Fix - Skip Zitadel OAuth discovery when analytics-lite omits the identity provider, retain local Grafana login, and restart Grafana when the auth configuration changes.
* Add - Optional Grafana ingress NetworkPolicy restricts access to configured Kubernetes peers without trusting identity headers.
### 0.244.0
**Release Date:** Wed Nov 18 15:05:48 UTC 2026
* Chore - Add Northbound team as code owners for dashboards
### 0.243.0
**Release Date:** Wed Nov 18 14:50:49 UTC 2026
* Feat - Add PCA SLA Reports customer dashboard and SLA Report Pipeline Diagnostics developer dashboard [Asana](https://app.asana.com/1/5557457880942/project/1208406814937360/task/1215298876401425?focus=true)
### 0.242.0
**Release Date:** Mon Nov 16 20:02:10 UTC 2026
* Fix - Make Grafana build validation construct the container image. [Asana](https://app.asana.com/1/5557457880942/project/1218315396184140/task/1218316666712637?focus=true)
### 0.241.0
**Release Date:** Fri Nov 13 15:52:33 UTC 2026
Feat - updating the Ignite dashboard to include retention budget and topic usage panels [Asana] (https://app.asana.com/1/5557457880942/project/1219234169851570/task/1220082374357816?focus=true)
### 0.240.0
**Release Date:** Fri Nov 13 14:44:16 UTC 2026
* Feat - Add metrics simulator with web UI and scenario support
* Feat - Add PCA SLA Reports customer dashboard [Asana](https://app.asana.com/1/5557457880942/project/1217595009525450/task/1220510137265491?focus=true)
### 0.239.0
**Release Date:** Fri Nov 13 13:51:23 UTC 2026
* Security - Refresh the Debian 12 runtime and add CloudOps build ownership. [Asana](https://app.asana.com/1/5557457880942/project/1212521992347795/task/1218511895480747?focus=true)
### 0.238.0
**Release Date:** Thu Nov 12 17:20:23 UTC 2026
### 0.237.0
**Release Date:** Wed Nov 11 01:38:30 UTC 2026
### 0.236.0
**Release Date:** Tue Nov 10 15:59:05 UTC 2026
### 0.235.0
**Release Date:** Mon Nov  9 13:37:44 UTC 2026
* Fix - Grafana's Prometheus datasource queries the bundled kube-prometheus-stack under its `/prometheus` route prefix, so dashboard panels no longer fail with "404 page not found". The URL can be overridden with the new `prometheusUrl` value (e.g. for an existing/external Prometheus).
### 0.234.0
**Release Date:** Thu Nov  5 19:09:52 UTC 2026
* Feat - Add PCA SLA Reports customer dashboard
### 0.233.0
**Release Date:** Mon Oct 26 17:12:04 UTC 2026
* Feat - Add the SLA Report Generator Prometheus metrics dashboard
### 0.232.0
**Release Date:** Fri Sep 18 14:06:52 UTC 2026
### 0.231.0
**Release Date:** Wed Sep  9 12:24:37 UTC 2026
### 0.230.0
**Release Date:** Thu Sep  3 17:31:39 UTC 2026
### 0.229.0
**Release Date:** Tue Aug 25 11:47:47 UTC 2026
### 0.228.0
**Release Date:** Fri Aug 21 07:37:40 UTC 2026
### 0.227.0
**Release Date:** Wed Aug  5 20:12:58 UTC 2026
- PCA component hardening: pin the governed Debian runtime by version and immutable digest. [ditp-32p.2.89](https://github.com/Accedian/docs/tree/main/projects/pca-component-hardening)

### 0.226.0
**Release Date:** Fri Jul 31 15:35:30 UTC 2026
* Feat - Update Roadrunner detailed dashboard [Asana](https://app.asana.com/1/5557457880942/project/1214071171407028/task/1216250937995216?focus=true)
* Feat - Update Telemtry Collector dashboard [Asana](https://app.asana.com/1/5557457880942/project/1214071171407028/task/1216250937995208?focus=true)
### 0.225.0
**Release Date:** Thu Jul  2 14:54:23 UTC 2026
* Feat - Add session limit Grafana dashboard panels [Asana](https://app.asana.com/1/5557457880942/project/1215148943927840/task/1215537234829497?focus=true)
### 0.224.0
**Release Date:** Tue Jun 23 12:54:25 UTC 2026
* Feat - Add Grafana dashboard for Opensearch in grafana-docker [Asana](https://app.asana.com/1/5557457880942/home/task/1214363848516089)
### 0.223.0
**Release Date:** Fri Jun 19 13:33:20 UTC 2026
* feat - New alerts for telemetry collector [Asana](https://app.asana.com/1/5557457880942/project/1214509400944248/task/1214984182674278?focus=true)
### 0.222.0
**Release Date:** Thu Jun 18 09:41:46 UTC 2026
* Fix - Migrate legacy Prometheus datasource UID -> 'prometheus' everywhere it is referenced [Asana](https://app.asana.com/1/5557457880942/task/1215800855315574?focus=true)
### 0.221.0
**Release Date:** Thu Jun 18 08:08:06 UTC 2026
#### Dashboards
Fix - move kubernetes stock dashboards into image to eliminate ConfigMap projection race [Asana](https://app.asana.com/1/5557457880942/project/1211126781333541/task/1215717950548382?focus=true)
### 0.220.0
**Release Date:** Fri Jun 12 15:14:56 UTC 2026
### 0.219.0
**Release Date:** Fri Jun 12 13:09:44 UTC 2026
* Fix - set Grafana prometheus datasource UID to prometheus to fix pod startup issue
### 0.218.0
**Release Date:** Tue Jun  9 17:20:54 UTC 2026
* Feat - Add Cerbos Authorization Metrics dashboard [Asana](https://app.asana.com/1/5557457880942/project/1212700598162622/task/1211002245600706?focus=true)
### 0.217.0
**Release Date:** Wed Jun  3 13:56:26 UTC 2026
* feat - New Rodrunner alerts for HA [Asana](https://app.asana.com/1/5557457880942/project/1214509400944248/task/1214984182379293?focus=true)
### 0.216.0
**Release Date:** Wed May 13 13:14:35 UTC 2026
### 0.215.0
**Release Date:** Mon May 11 13:21:16 UTC 2026
### 0.214.0
**Release Date:** Tue May  5 14:15:06 UTC 2026
### 0.213.0
**Release Date:** Wed Apr 29 15:20:52 UTC 2026
### 0.212.0
**Release Date:** Thu Apr  9 13:44:48 UTC 2026
* Feat - Add new Roadrunner kpi [Asana](https://app.asana.com/1/5557457880942/project/1213641333520518/task/1213560036883429?focus=true)
### 0.211.0
**Release Date:** Wed Apr  1 14:23:58 UTC 2026
### 0.210.0
**Release Date:** Fri Jan 23 11:17:15 UTC 2026
### 0.209.0
**Release Date:** Fri Jan 23 07:56:15 UTC 2026
* Analytics-Streamer API - add dashboard for exporters functionality [Asana](https://app.asana.com/1/5557457880942/project/1211305378286035/task/1212211335290425?focus=true)
### 0.208.0
**Release Date:** Thu Dec 11 20:11:28 UTC 2025
### 0.207.0
**Release Date:** Tue Oct 28 17:53:15 UTC 2025
* SBE - Replaced Kafka lag for latent, alert, and streamingApp to use Kafka consumer group [Asana](https://app.asana.com/1/5557457880942/project/1210730962903478/task/1210416581699531)
### 0.206.0
**Release Date:** Tue Oct 28 15:11:38 UTC 2025
* SBE - remove datasource ids for SNMP related widgets from RR dashboard in Grafana (Asana)[https://app.asana.com/1/5557457880942/project/1208396396222905/task/1211316934856267?focus=true]
### 0.202.0
**Release Date:** Wed Oct  8 15:32:33 UTC 2025
### 0.201.0
**Release Date:** Thu Oct  2 12:37:30 UTC 2025
* Alert Service - add MQTT metrics [Asana](https://app.asana.com/1/5557457880942/project/1207589908338262/task/1211097394491836?focus=true)
### 0.200.0
**Release Date:** Wed Sep 17 19:25:11 UTC 2025
* Feat - Add spark_executor_runTime metric to spark resources dashboard [Asana](https://app.asana.com/1/5557457880942/project/1211248085470096/task/1211362440163023?focus=true)
* Fix - Fix latentlag widget labels on spark ingestion and lag dashboard [Asana](https://app.asana.com/1/5557457880942/project/1211248085470096/task/1209459846414109?focus=true)
* Fix - fix  recCount metric in object type dashboard [Asana](https://app.asana.com/1/5557457880942/project/1207093596205090/task/1209718397287266?focus=true)
* Fix - Fix Micro Batch Duration Panel [Asana](https://app.asana.com/1/5557457880942/project/1207093596205090/task/1211293213793482?focus=true)
* Fix - Remove spark-latent.* from Latent Lag board [Asana](https://app.asana.com/1/5557457880942/project/1207093596205090/task/1211211264951639?focus=true)
* Feat - Add Disk Spill, Executor Heap and Storage Heap Metric Panels to the Spark Resource Board [Asana](https://app.asana.com/1/5557457880942/project/1207093596205090/task/1211140224141531?focus=true)
### 0.199.0
**Release Date:** Mon Aug 25 13:46:38 UTC 2025
* Bellhop - add grafana metrics [Asana](https://app.asana.com/1/5557457880942/project/1208396415867905/task/1210917120745193?focus=true)
### 0.198.0
**Release Date:** Mon Aug 18 14:39:05 UTC 2025
* Fix : Upgrade Grafana to 12.1 [Asana](https://app.asana.com/1/5557457880942/project/1205788273681601/task/1211033711104698)

### 0.197.0
**Release Date:** Tue Aug 12 19:53:18 UTC 2025
* Feat: Added couchdb open files visualization [Asana](https://app.asana.com/1/5557457880942/project/1209995884249985/task/1208812558422718)
### 0.196.0
**Release Date:** Tue Jul 29 22:34:09 UTC 2025
### 0.195.0
**Release Date:** Tue Jul 29 20:17:32 UTC 2025
* Fix - install plugins in docker image [Asana](https://app.asana.com/1/5557457880942/project/1209953122701122/task/1210916325455858?focus=true)
### 0.194.0
**Release Date:** Fri Jul 25 18:18:51 UTC 2025
* Fix: replaced spark_jvm_total_max metric by spark_jvm_heap_max [Asana](https://app.asana.com/1/5557457880942/project/1209436862688301/task/1210628331206354)
### 0.193.0
**Release Date:** Fri Jul 18 18:33:54 UTC 2025
* Feat: Update spark ingestion and lag dashboard with fm-alert metrics [Asana Task](https://app.asana.com/1/5557457880942/project/1210039614117048/task/1210823760990026?focus=true)
### 0.192.0
**Release Date:** Mon Jun 23 12:08:23 UTC 2025
### 0.191.0
**Release Date:** Wed Jun 11 17:07:24 UTC 2025
### 0.190.0
**Release Date:** Mon Jun  9 20:33:07 UTC 2025
* Add k8s dashboards
### 0.189.0
**Release Date:** Fri Jun  6 19:37:18 UTC 2025
* helm chart transition
### 0.188.0
**Release Date:** Tue May 20 14:51:32 UTC 2025
* Feat: alert policies dashboard [Asana Task](https://app.asana.com/1/5557457880942/project/1209680023328208/task/1209680031105494)
### 0.187.0
**Release Date:** Wed Apr  9 05:53:11 UTC 2025
* Feat: RA Collector new metrics [Asana](https://app.asana.com/0/1207589770978424/1209422869430676)
### 0.186.0
**Release Date:** Wed Apr  9 05:46:33 UTC 2025
* Feat - Telemetry collector gNMI Dial-InSessions [Asana Task](https://app.asana.com/0/1208710430783776/1209596611997486/f)
### 0.185.0
**Release Date:** Tue Apr  1 10:15:13 UTC 2025
* Chore - Remove deprecated MOSummary Consolidator dashboard [Asana](https://app.asana.com/0/1207589688527784/1207591434688730/f)
### 0.184.0
**Release Date:** Fri Mar 14 18:36:31 UTC 2025
* Feat - Add StitchitMetrics dashboard [Asana Task](https://app.asana.com/1/5557457880942/project/1209448326140601/task/1209354053207590)
### 0.183.0
**Release Date:** Tue Mar 11 15:57:56 UTC 2025
* Fix: Druid Supervisor State metrics [Asana Task](https://app.asana.com/0/1207589773532684/1209536525639394)
* Fix: Prometheus Node Value Reporting [Asana Task](https://app.asana.com/0/1207589773532684/1209536525639399)
### 0.182.0
**Release Date:** Thu Mar  6 14:22:45 UTC 2025
* Feat - Update gather dashboard to include Dgraph [Asana](https://app.asana.com/0/1209448326140601/1209354053207590)
### 0.181.0
**Release Date:** Tue Feb 25 20:58:31 UTC 2025
### 0.180.0
**Release Date:** Tue Feb 25 20:45:23 UTC 2025
* Feat: Druid Supervisor healthy metrics [Asana Task](https://app.asana.com/0/1207589773532684/1209443436843580)
### 0.179.0
**Release Date:** Tue Feb 25 20:22:36 UTC 2025
### 0.178.0
**Release Date:** Fri Feb 21 15:08:30 UTC 2025
* Fix: Sky-Topo Dashboard not loading [Asana Task](https://app.asana.com/0/1207589773532684/1208845582538486)
### 0.177.0
**Release Date:** Tue Feb 18 21:01:49 UTC 2025
* Feat: Sky-Topo Dashboard [Asana Task](https://app.asana.com/0/1207589773532684/1208845582538486)
### 0.176.0
**Release Date:** Fri Jan 31 20:34:35 UTC 2025
### 0.175.0
**Release Date:** Fri Jan 31 20:15:41 UTC 2025
### 0.174.0
**Release Date:** Fri Jan 31 19:59:46 UTC 2025
### 0.173.0
**Release Date:** Fri Jan 31 19:20:05 UTC 2025
* Fix - Update latet grafana for CORONA Fix [Asana](https://app.asana.com/0/1205788273681601/1209266352230632)
### 0.172.0
**Release Date:** Thu Jan 30 20:49:30 UTC 2025
### 0.171.0
**Release Date:** Thu Jan 30 20:20:10 UTC 2025
Move on BES Builder model
### 0.170.0 
**Release Date:** Thu Dec 19 16:54:32 UTC 2024     
* Adding latest Node Exporter(v2) Dashboard [Asana](https://app.asana.com/0/1207091151692154/1208839414967020/f)
### 0.169.0 
**Release Date:** Wed Dec 18 14:07:17 UTC 2024     
* Sky Topo Node Processor dashboard [Asana](https://app.asana.com/0/1208406814937360/1208044348370600/f)
### 0.168.0 
**Release Date:** Fri Dec 13 14:51:33 UTC 2024     
* Adding new metrics and logging for csv files validation [Asana](https://app.asana.com/0/1208319030362516/1208447007098038/f)
### 0.167.0 
**Release Date:** Tue Dec  3 12:51:07 UTC 2024     
* Feat - Add dashboard for ra collector [Asana](https://app.asana.com/0/1207589770978424/1208222207550153/f)
### 0.166.0 
**Release Date:** Tue Nov 26 18:57:47 UTC 2024     
Fix - Update record count panel with updated metric labels due to spark upgrade [Asana](https://app.asana.com/0/1207966128668826/1208739770836196/f)
### 0.165.0 
**Release Date:** Wed Oct 30 09:09:05 UTC 2024     
* New graphs for MQTT and SNMP Trap messages and MQTT / SNMP service start/stop count [Assana](https://app.asana.com/0/1208319030362516/1208546743487066/f)
### 0.164.0 
**Release Date:** Fri Oct 18 14:18:57 UTC 2024     
* Fix - missing charts from spark Ingestion and Lag [Asana](https://app.asana.com/0/1207589910511516/1208521223214145/f)
* Fix - Telemetry Collector charts data source labeling [Asana](https://app.asana.com/0/1207589910511516/1208524073684153/f)
* Fix - Tech Support Report Tool charts in Grafana report datasource not found [Asana](https://app.asana.com/0/1207589910511516/1208524073684147/f)
### 0.163.0 
**Release Date:** Thu Oct 10 12:23:56 UTC 2024     
* Feat - Add dashboard for Skylight-AAA [Asana](https://app.asana.com/0/1207589688934697/1207591487804448/f)
### 0.162.0 
**Release Date:** Mon Sep 30 10:40:41 UTC 2024     
* Fix - RR metrics coming from Foxtrot missing labels [Asana](https://app.asana.com/0/1208396396222905/1208420691524941/f)
### 0.161.0 
**Release Date:** Fri Sep 27 08:02:36 UTC 2024     
Update capture-sensor dashboard
### 0.160.0 
**Release Date:** Wed Sep 25 13:36:01 UTC 2024     
- Fix - Optimize Number of MOs panel in spark Ingestion and Lag dashborad [Asana](https://app.asana.com/0/1207589686024250/1208266838371249/f)
- Feat - Add Number of Monitored Objects panel to spark ingestion and lag dashboard [Asana](https://app.asana.com/0/1207589686024250/1207768839321331/f)
### 0.159.0 
**Release Date:** Thu Aug  1 12:29:49 UTC 2024     
Extend roadrunner dashboard with foxrot metrics [Asana](https://app.asana.com/0/1207589771375551/1207591718072293/f)
### 0.158.0 
**Release Date:** Wed Jul 31 06:57:24 UTC 2024     
New dashboard for Remote Tech Support Tool Triggering [Asana](https://app.asana.com/0/1206854387585413/1207408549485181/f)
### 0.157.0 
**Release Date:** Fri Jun  7 14:43:41 UTC 2024     
* Feat - Add dashboard for Telemetry Collector [Asana](https://app.asana.com/0/1206812330405242/1207416630261414/f)
### 0.156.0 
**Release Date:** Mon Apr 29 17:20:15 UTC 2024     
Change - Plugins installed at build time and delivered with container rather than downloading each time on startup (Fixes OnPrem/Airgap) [Asana](https://app.asana.com/0/1164034792466845/1207030749728887/f)
### 0.155.0 
**Release Date:** Mon Mar 18 21:09:17 UTC 2024     
* Fix - ingestion validations dashboard for Gather adjustments for gauge metrics usage [Asana](https://app.asana.com/0/1203450045248205/1206694555908557/f)
### 0.154.0 
**Release Date:** Thu Mar 14 19:16:36 UTC 2024     
* Feat - pacemaker addition to ingestion dashboard [Asana](https://app.asana.com/0/1205804467494021/1205817814251795)
### 0.153.0 
**Release Date:** Fri Mar  8 16:49:45 UTC 2024     
Change MQTT connection status gauge to connection error counter [Asana](https://app.asana.com/0/1205807473497888/1206699347844306/f)
### 0.152.0 
**Release Date:** Thu Mar  7 08:51:20 UTC 2024     
Change Roadrunner Foxtrot connection status gauge to connection error counter [Asana](https://app.asana.com/0/1205807473497888/1206699347844306/f)
### 0.151.0 
**Release Date:** Mon Feb 12 17:29:00 UTC 2024     
* Roadrunner data flow dashboard [Asana](https://app.asana.com/0/1205807473497888/1205891361597234/f)
### 0.150.0 
**Release Date:** Thu Jan 18 16:16:37 UTC 2024     
### 0.149.0 
**Release Date:** Wed Nov 22 19:06:56 UTC 2023     
* Fix -> Updated grafana, OS and gosu versions as a result of TPS audit [Asana](https://app.asana.com/0/1164034792466845/1205921006706939/f)
### 0.148.0 
**Release Date:** Thu Nov  2 09:44:17 UTC 2023     
* Roadrunner: add connectorId to Roadrunner Connection Status panel legend [Asana](https://app.asana.com/0/1203946223090617/1205293981648408/f)
### 0.147.0 
**Release Date:** Wed Oct 18 10:23:32 UTC 2023     
### 0.146.0 
**Release Date:** Mon Oct  2 14:02:20 UTC 2023     
### 0.145.0 
**Release Date:** Tue Sep 26 13:24:02 UTC 2023     
### 0.144.0 
**Release Date:** Thu Sep 21 12:50:43 UTC 2023     
Added dashboard for tracking gather ingestion profile and dict. validation violations [Asana](https://app.asana.com/0/1203450045248205/1205384205616160/f)
### 0.143.0 
**Release Date:** Wed Sep  6 10:36:10 UTC 2023     
### 0.142.0 
**Release Date:** Tue Sep  5 10:51:22 UTC 2023     
### 0.141.0 
**Release Date:** Tue Aug 22 08:30:10 UTC 2023     
### 0.140.0 
**Release Date:** Fri Aug 18 07:38:17 UTC 2023     
Updateserver: Metrics of failing RR updates [Asana](https://app.asana.com/0/1204139580644856/1205255390048901/f)
### 0.139.0 
**Release Date:** Fri Aug 11 07:41:53 UTC 2023     
* Updateserver: Prometheus metric about RR update reverted to a deployed version [Asana](https://app.asana.com/0/1204139580644856/1204768697549331/f)
### 0.138.0 
**Release Date:** Fri Aug  4 10:08:19 UTC 2023     
### 0.137.0 
**Release Date:** Thu Jul 13 15:29:37 UTC 2023     
* Updated Ignite dashboard [Asana}(https://app.asana.com/0/1204169067576059/1204678609258960) and [Asana](https://app.asana.com/0/1204169067576059/1204986867964301)
### 0.136.0 
**Release Date:** Thu Jul  6 08:20:29 UTC 2023     
### 0.135.0 
**Release Date:** Wed Jul  5 18:37:55 UTC 2023     
### 0.134.0 
**Release Date:** Wed Jun 28 15:36:57 UTC 2023     
* Update Spark Ingestion and Lag Board with new  table panel [Asana](https://app.asana.com/0/1133479128121896/1204473156793164/f)
### 0.133.0 
**Release Date:** Wed Jun 28 08:04:58 UTC 2023     
Metrics for rollback'ed updates [Asana](https://app.asana.com/0/1204139580644856/1204768697549326/f)
### 0.132.0 
**Release Date:** Mon Jun 26 20:00:24 UTC 2023     
* Adding multi host compatible grafana dashboard
### 0.131.0 
**Release Date:** Wed Jun 21 12:52:46 UTC 2023     
* Fix - Foxtrot intances up datasource [Asana](https://app.asana.com/0/1203669339406776/1202458568143107/f)
### 0.130.0 
**Release Date:** Tue Jun 20 14:06:51 UTC 2023     
### 0.129.0 
**Release Date:** Fri Jun 16 19:54:38 UTC 2023     
### 0.128.0 
**Release Date:** Fri Jun 16 14:28:44 UTC 2023     
* Update Spark Ingestion and Lag Board with new panel [Asana](https://app.asana.com/0/1133479128121896/1204473156793164/f)
### 0.127.0 
**Release Date:** Fri Jun 16 13:33:38 UTC 2023     
* Add REST API Call duration panel to Foxtrot dashboard [Asana](https://app.asana.com/0/1203669339406776/1202458568143107/f)
### 0.126.0 
**Release Date:** Thu Jun 15 12:19:30 UTC 2023     
### 0.125.0 
**Release Date:** Thu Jun  8 15:04:03 UTC 2023     
### 0.124.0 
**Release Date:** Mon Jun  5 15:30:43 UTC 2023     
* Update Spark Ingestion and Lag Board with new topic[Asana](https://app.asana.com/0/1133479128121896/1204190306654517)
* Support Multiple Ignite Nodes [Asana](https://app.asana.com/0/1202176318424854/1204427100421145)
### 0.123.0 
**Release Date:** Tue May 30 13:56:10 UTC 2023     
* Update ObjectTypeMetrics grafana board [Asana](https://app.asana.com/0/1133479128121896/1203519344322276/f)

### 0.122.0 
**Release Date:** Fri May 26 11:58:58 UTC 2023     
### 0.121.0 
**Release Date:** Fri May 19 13:40:22 UTC 2023     
### 0.120.0 
**Release Date:** Mon May 15 09:27:24 UTC 2023     
### 0.119.0 
**Release Date:** Fri May 12 13:07:38 UTC 2023     
Roadrunner update server, dashboard tuning [Asana](https://app.asana.com/0/1204139580644856/1204105776993399/f)
### 0.118.0 
**Release Date:** Tue May  9 17:33:41 UTC 2023     
* Remove Deprecated Spark Ingestion and Lag Grafana Dashboard widget "Contemporary Batch Job Work Queue Lag" [Asana](https://app.asana.com/0/1200469496011803/1204449738364582/f)

### 0.117.0
**Release Date:** Fri May  5 11:49:51 UTC 2023     
Roadrunner update server [Asana](https://app.asana.com/0/1204139580644856/1204105776993399/f)
### 0.116.0
**Release Date:** Thu May  4 07:26:22 UTC 2023     
* Foxtrot dashboards for handlers [Asana](https://app.asana.com/0/1203669339406776/1202458568143107/f)
### 0.115.0
**Release Date:** Wed Apr 26 16:04:35 UTC 2023     
* Change default time range for Spark Ingestion and Lag dashboard [Asana](https://app.asana.com/0/1201489317584292/1204415956101184/f)

### 0.114.0
**Release Date:** Wed Apr 26 15:37:12 UTC 2023     
### 0.113.0
**Release Date:** Tue Apr 18 15:38:53 UTC 2023     
* Fix - Clean up of Roadrunner(Detailed) dashboard [Asana](https://app.asana.com/0/1199733373661982/1204359876608337/f)
### 0.112.0
**Release Date:** Wed Apr 12 18:02:14 UTC 2023     
Fix - add panel to adh-fedex dashboard for RR websocket teardown/rejection counts [Asana] (https://app.asana.com/0/1201489317584292/1204359876608335/f)
### 0.111.0
**Release Date:** Wed Apr 12 11:59:24 UTC 2023     
* Fix - appropriate default values for variables in clickhouse-dashboard-cluster
### 0.110.0
**Release Date:** Tue Apr 11 07:45:49 UTC 2023     
* Feat - Foxtrot Postgres call time panel [Asana Task](https://app.asana.com/0/1203669339406776/1202458568143107/f)
### 0.109.0
**Release Date:** Tue Apr  4 13:06:27 UTC 2023     
* Feat - bootstrap Foxtrot dashboard [Asana Task](https://app.asana.com/0/1203669339406776/1202458568143107/f)
### 0.108.0
**Release Date:** Tue Mar 28 20:02:13 UTC 2023     
* Feat - Analytics Streamer add metric to track gNMI client side delay [Asana Task](https://app.asana.com/0/520715087448241/1204259913485253)
### 0.107.0
**Release Date:** Mon Mar  6 20:59:36 UTC 2023     
* Fix: Update gNMI dashboard to support multiple analytics-streamers [Asana](https://app.asana.com/0/1202876257534184/1204119453925966)
### 0.106.0
**Release Date:** Thu Feb 16 10:41:22 UTC 2023     
* New dashboard for alert service + fixing rate interval [Asana](https://app.asana.com/0/1202421299651189/1203974162946127/f)
### 0.105.0
**Release Date:** Tue Feb 14 12:37:19 UTC 2023     
* Fix: Metrics for alert service - micro tca alerts were not included [Asana](https://app.asana.com/0/1202421299651189/1203965761436765/f)
### 0.104.0
**Release Date:** Mon Feb 13 22:13:41 UTC 2023     
* Feat: MOSummaryConsolidator Delta dashboard from running job [Asana Task](https://app.asana.com/0/1133479128121896/1203328848884985/f)
### 0.103.0
**Release Date:** Fri Feb 10 14:53:24 UTC 2023     
### 0.102.0
**Release Date:** Fri Feb 10 08:32:53 UTC 2023     
* Fix: Refactoring of alert service dashboard [Asana](https://app.asana.com/0/1202421299651189/1203936039863649/f)
### 0.101.0
**Release Date:** Thu Feb  9 19:10:10 UTC 2023
* Feat - Update Roadrunner dashboard with new Persistence Service and Failed Files metrics [Asana](https://app.asana.com/0/1199574676083399/1203337433864712/f)
### 0.100.0
**Release Date:** Wed Feb  8 09:40:09 UTC 2023
* Fix: Metrics for alert service api calls not shown correctly [Asana](https://app.asana.com/0/1202421299651189/1203882620723234/f)
### 0.99.0
**Release Date:** Wed Feb  1 14:15:40 UTC 2023     
### 0.98.0
**Release Date:** Thu Jan 26 16:09:11 UTC 2023     
* Feat: New Fedex Dashboard [Asana](https://app.asana.com/0/1203411329194882/1203411329194909/f)
### 0.97.0
**Release Date:** Thu Jan 26 15:00:18 UTC 2023     
### 0.96.0
**Release Date:** Tue Jan 10 12:10:20 UTC 2023     
* Fix Alert Service dashboard - plugin not supported [Asana](https://app.asana.com/0/1202421299651189/1203672766314299/f)
### 0.95.0
**Release Date:** Mon Jan  9 11:16:48 UTC 2023     
* Alert Service - dashboard uid change
### 0.94.0
**Release Date:** Mon Jan  9 10:19:39 UTC 2023     
* Alert Service - dashboard name change
### 0.93.0
**Release Date:** Fri Dec 30 12:51:22 UTC 2022     
### 0.92.0
**Release Date:** Wed Dec 21 08:52:55 UTC 2022     
* Alert Service - Modify dashboard and add new panel with metrics [Asana](https://app.asana.com/0/1202421299651189/1203447968630095/f)
### 0.91.0
**Release Date:** Tue Dec 20 20:46:43 UTC 2022     
* Add alert-export dashboard
### 0.90.0
**Release Date:** Thu Dec 15 14:48:46 UTC 2022     
* Add mo-summary topic to spark Ingestion and Lag panels
* Add new panel and edit existing panels in Spark Batch Jobs Monitoring Dashboard [Asana Task](https://app.asana.com/0/0/1203536422256547/f)
### 0.89.0
**Release Date:** Mon Dec 12 20:20:34 UTC 2022     
* Fix: gNMI dashboard unavailable

### 0.88.0
**Release Date:** Mon Dec 12 20:10:41 UTC 2022     
### 0.86.0
**Release Date:** Tue Dec  6 16:27:44 UTC 2022     
* Alert Service - Extract alerts metrics dashboard from gather [Asana](https://app.asana.com/0/1202421299651189/1203447968630089/f)
### 0.85.0
**Release Date:** Tue Dec  6 16:23:00 UTC 2022     
* Added Ignite and Analytics-streamer dashboards
### 0.84.0
**Release Date:** Wed Nov 30 18:55:42 UTC 2022     
* Feat - Add PersistenceService metrics to the Roadrunner dashboard [Asana](https://app.asana.com/0/1199574676083399/1203406613035602/f)
### 0.83.0
**Release Date:** Mon Oct  3 08:56:42 UTC 2022     
### 0.82.0
**Release Date:** Wed Sep 28 20:27:42 UTC 2022     
* Feat - Add Latent Batch partitions count panel to sparkIngestionndLag [Asana](https://app.asana.com/0/1133479128121896/1202716334041153/f)

### 0.80.0
**Release Date:** Wed Sep  7 20:12:57 UTC 2022     
### 0.79.0
**Release Date:** Tue Aug 23 18:33:31 UTC 2022     
* Feat - Add new panels to Roadrunner (detailed) dashboard [Asana Task](https://app.asana.com/0/1202678428957543/1202678428957547/f)
### 0.78.0
**Release Date:** Thu Jul 21 18:57:17 UTC 2022     
* Fix: Remove references to ENV variables [Asana Task](https://app.asana.com/0/1202511350916992/1202547980823243/f)
### 0.77.0
**Release Date:** Wed Jul 20 16:08:57 UTC 2022     
### 0.77.0
**Release Date:** Wed Jul 20 12:21:23 UTC 2022
* Feat: New Custom Reports Dashboard
[Asana Task](https://app.asana.com/0/1201825567223644/1202005753652075/f)
### 0.76.0
**Release Date:** Thu Jul 14 20:36:48 UTC 2022    
* Feat - New RR Dashboard with some APIMode and more detailed metrics [Asana Task](https://app.asana.com/0/1202511350916992/1202547980823243/f)
### 0.75.0
**Release Date:** Wed Jul  6 12:37:23 UTC 2022     
### 0.74.0
**Release Date:** Thu May 19 16:00:36 UTC 2022     
* Fix -Add avg/current values to RecordCount panel on Spark ingestion Dashboard : https://app.asana.com/0/1201487391697105/1202064245081710/f
* Fix - Update spak Disk utilisation panel to support monitoring deployments running sparkworker nodes
### 0.73.0
**Release Date:** Wed May 11 07:46:11 UTC 2022     
### 0.70.0
**Release Date:** Mon Apr 11 17:02:18 UTC 2022     
### grafana-docker
* Fix - clock plugin and make provisioned dashbaords saveable
* Feat - Add in Object Type Metrics provisioned dashboard
### 0.69.0
**Release Date:** Fri Apr  8 19:11:03 UTC 2022     
### 0.68.0
**Release Date:** Fri Apr  8 18:45:29 UTC 2022     
### 0.67.0
**Release Date:** Tue Apr  5 11:56:39 UTC 2022     
### 0.66.0
**Release Date:** Wed Mar 30 20:45:58 UTC 2022     
### 0.65.0
**Release Date:** Fri Mar 18 13:57:19 UTC 2022     
### 0.64.0
**Release Date:** Wed Mar 16 14:21:24 UTC 2022     
### 0.63.0
**Release Date:** Tue Mar 15 13:44:36 UTC 2022     
### 0.62.0
**Release Date:** Mon Mar 14 16:21:42 UTC 2022     
### 0.62.0
**Release Date:** Fri Mar 11 11:31:48 UTC 2022
*Feat:Added Batch Job Monitoring dashboard
*Feat:Added a new panel to Spark Ingestion and Lag dashboard
*Fix: Added DOCKER_DEFAULT_PLATFORM for cross compilation     
### 0.61.0
**Release Date:** Mon Nov 15 11:31:48 UTC 2021  
### 0.60.0
**Release Date:** Thu Oct  7 15:30:26 UTC 2021     
* Fix - Update LicenseMetrics dashboard for FlowAnalysisPerMinute
### 0.59.0
**Release Date:** Wed Jul 14 17:42:10 UTC 2021     
* Feat: Add OMS Panels to RR Dashboard
### 0.58.0
**Release Date:** Mon Jul 12 17:00:13 UTC 2021     
* Add missing variable for License Metrics dashboard
### 0.57.0
**Release Date:** Mon Jun 28 13:19:58 UTC 2021     
### 0.56.0
**Release Date:** Thu Jun 17 01:12:43 UTC 2021     
* Add Dashboard for License Metrics
### 0.55.0
**Release Date:** Wed May  5 16:01:58 UTC 2021     
* Add dashboard for Roadrunner
### 0.54.0
**Release Date:** Fri Apr 16 12:52:12 UTC 2021     
### 0.53.0
**Release Date:** Thu Apr 15 14:44:36 UTC 2021     
### 0.52.0
**Release Date:** Tue Apr  6 09:56:31 UTC 2021     
### 0.51.0
**Release Date:** Tue Mar  2 00:01:16 UTC 2021     
* Feat - Add Spark Resources dashboard
### 0.50.0
**Release Date:** Thu Jan 28 10:41:35 UTC 2021     
### 0.49.0
**Release Date:** Thu Jan 21 16:20:54 UTC 2021     
### 0.48.0
**Release Date:** Wed Jan 20 22:11:48 UTC 2021     
### 0.47.0
**Release Date:** Fri Jan 15 19:12:48 UTC 2021     
### 0.46.0
**Release Date:** Thu Jan 14 12:35:48 UTC 2021     
### 0.45.0
**Release Date:** Thu Nov 26 21:14:27 UTC 2020     
### 0.44.0
**Release Date:** Tue Nov 17 14:57:54 UTC 2020     
### 0.43.0
**Release Date:** Mon Nov 16 16:48:52 UTC 2020     
### 0.42.0
**Release Date:** Thu Aug 20 18:30:37 UTC 2020     
### 0.41.0
**Release Date:** Thu Aug 20 16:31:37 UTC 2020     
### 0.40.0
**Release Date:** Wed Aug 12 19:16:33 UTC 2020     
* Feat - Added SSH Logins Dashboard to monitor SSH access to VMs
### 0.39.0
**Release Date:** Fri Jul 17 11:28:07 UTC 2020     
### 0.38.0
**Release Date:** Mon May 11 11:44:34 UTC 2020     
### 0.37.0
**Release Date:** Mon May 11 09:19:35 UTC 2020     
### 0.36.0
**Release Date:** Tue May  5 16:39:53 UTC 2020     
### 0.35.0
**Release Date:** Thu Apr 30 14:50:18 UTC 2020     
* Feat - Adding alerting dashboard
### 0.34.0
**Release Date:** Wed Apr  8 16:30:16 UTC 2020     
### 0.33.0
**Release Date:** Wed Apr  8 16:25:21 UTC 2020     
### 0.32.0
**Release Date:** Mon Mar  9 12:57:22 UTC 2020     
### 0.31.0
**Release Date:** Thu Feb  6 12:59:34 UTC 2020     
### 0.30.0
**Release Date:** Wed Feb  5 13:22:48 UTC 2020     
### 0.29.0
**Release Date:** Fri Nov 15 16:41:28 UTC 2019     
### 0.28.0
**Release Date:** Mon Nov 11 18:37:09 UTC 2019     
### 0.27.0
**Release Date:** Tue Nov  5 20:03:59 UTC 2019     
### 0.26.0
**Release Date:** Fri Oct  4 18:53:35 UTC 2019     
* Fix - change URL of grafana debian image. File renamed in S3
### 0.25.0
**Release Date:** Wed Sep 18 12:50:52 UTC 2019     
* Fix - update spark panel titles
### 0.24.0
**Release Date:** Fri Sep 13 17:00:44 UTC 2019     
* Fix - updated spark prometheus metrics to include topic (npav-ts-metrics-multi-topic)
### 0.23.0
**Release Date:** Tue Jul 30 17:33:01 UTC 2019     
### 0.22.0
**Release Date:** Mon Apr  8 17:47:25 UTC 2019     
### 0.21.0
**Release Date:** Mon Apr  8 16:48:35 UTC 2019     
* Fix - remove duplicate panel in Spark dashboard
### 0.20.0
**Release Date:** Mon Apr  8 14:49:00 UTC 2019     
* Feat - updated Spark dashboard to go with the Spark cluster changes
### 0.19.0
**Release Date:** Wed Mar 27 13:58:53 UTC 2019     
### 0.18.0
**Release Date:** Tue Mar 26 22:43:53 UTC 2019     
* Feature - added the DONT_COPY_STOCK_DASHBOARDS env variable to not import default prov datasources and dashboards (and start without nothing)
### 0.17.0
**Release Date:** Tue Mar 26 15:04:33 UTC 2019     
* Fix - Delete the content of based directories for pre-provisinning, not the directory (this allows to mount the directory as docker volumes)
### 0.16.0
**Release Date:** Mon Mar 25 20:53:39 UTC 2019     
* Feature - Added support for gce_oauth_key and gce_oauth_secret. When these values are set as docker secret (in swarm mode), they will be expanded to GF_AUTH_GOOGLE_CLIENT_ID and GF_AUTH_GOOGLE_CLIENT_SECRET respectively, so that grafana can use oauth

### 0.15.0
**Release Date:** Thu Dec  6 13:28:07 UTC 2018     
### 0.14.0
**Release Date:** Fri Nov 16 16:30:48 UTC 2018     
### 0.13.0
**Release Date:** Thu Oct 18 14:44:46 UTC 2018     
### 0.12.0
**Release Date:** Wed Oct 17 19:07:57 UTC 2018     
### 0.11.0
**Release Date:** Tue Sep 25 22:34:47 UTC 2018     
* Feature - update Spark dashboard with lag metrics
### 0.10.0
**Release Date:** Wed Sep  5 14:29:23 UTC 2018     
* Feature - update Spark dashboard
### 0.9.0
**Release Date:** Mon Aug 20 19:09:02 UTC 2018     
### 0.8.0
**Release Date:** Mon Aug 20 18:36:07 UTC 2018     
* Feature - add Spark dashboard
### 0.7.0
**Release Date:** Wed May  9 21:29:17 UTC 2018     
* Feature - Fixed prometheus datasource to worked with the unified URL datahub scheme
### 0.6.0
**Release Date:** Fri Mar  2 21:57:33 UTC 2018     
### 0.5.0
**Release Date:** Fri Mar  2 20:54:59 UTC 2018     
* feature - adding go and gather dashboards.
### 0.4.0
**Release Date:** Fri Mar  2 20:37:01 UTC 2018     
### 0.3.0
**Release Date:** Wed Feb 28 21:17:09 UTC 2018     
### 0.2.0
**Release Date:** Wed Feb 28 19:25:31 UTC 2018     
### 0.1.0
**Release Date:** Wed Feb 28 19:17:58 UTC 2018

