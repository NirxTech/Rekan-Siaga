// Disposable local PostgreSQL/WASM check for the Sentinel migration.
// Synthetic fixtures only; this test makes no network or Supabase Cloud calls.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { PGlite } from '../.tools/sql-runtime/node_modules/@electric-sql/pglite/dist/index.js'

const db = await PGlite.create()
const migration = readFileSync('supabase/migrations/20261115090000_sentinel_internal_monitoring.sql', 'utf8')
const rollback = readFileSync('supabase/rollbacks/20261115090000_sentinel_internal_monitoring.rollback.sql', 'utf8')
const caseMigration = readFileSync('supabase/migrations/20261115120000_sentinel_staff_case_creation.sql', 'utf8')
const caseRollback = readFileSync('supabase/rollbacks/20261115120000_sentinel_staff_case_creation.rollback.sql', 'utf8')
const casePreflight = readFileSync('supabase/migrations/20261115120000_sentinel_staff_case_creation_preflight_readonly.sql', 'utf8')
const casePostflight = readFileSync('supabase/migrations/20261115120000_sentinel_staff_case_creation_postflight_readonly.sql', 'utf8')
const preflight = readFileSync('supabase/migrations/20261115090000_sentinel_internal_monitoring_preflight_readonly.sql', 'utf8')
const postflight = readFileSync('supabase/migrations/20261115090000_sentinel_internal_monitoring_postflight_readonly.sql', 'utf8')
const p4Migration = readFileSync('supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract.sql', 'utf8')
const p4Preflight = readFileSync('supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract_preflight_readonly.sql', 'utf8')
const p4Postflight = readFileSync('supabase/migrations/20261201090000_sentinel_p4_rekanvision_contract_postflight_readonly.sql', 'utf8')
const p4Rollback = readFileSync('supabase/rollbacks/20261201090000_sentinel_p4_rekanvision_contract.rollback.sql', 'utf8')
const p4HistoricalQuality = readFileSync('docs/sql/p4-c4-historical-quality-readonly.sql', 'utf8')
const checks = []
const query = async (sql, params = []) => (await db.query(sql, params)).rows
const check = async (name, fn) => { await fn(); checks.push(name); console.log(`PASS ${name}`) }
const setIdentity = async (userId, role) => {
  await db.query("SELECT set_config('request.jwt.claim.sub',$1,false), set_config('request.jwt.claim.role',$2,false)", [userId ?? '', role])
}
const runAs = async (role, fn) => {
  await db.exec(`SET ROLE ${role}`)
  try { return await fn() } finally { await db.exec('RESET ROLE') }
}
const adminId = '00000000-0000-4000-8000-000000000001'
const deniedId = '00000000-0000-4000-8000-000000000002'
const eventId = '10000000-0000-4000-8000-000000000001'
const observationEventId = '10000000-0000-4000-8000-000000000002'
const unknownObservationEventId = '10000000-0000-4000-8000-000000000003'
const operatorId = '00000000-0000-4000-8000-000000000003'

try {
  await db.exec(`
    CREATE ROLE anon;
    CREATE ROLE authenticated;
    CREATE ROLE service_role BYPASSRLS;
    CREATE SCHEMA auth;
    CREATE SCHEMA storage;
    CREATE TABLE auth.users(id uuid PRIMARY KEY);
    CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
      SELECT nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
    $$;
    CREATE FUNCTION auth.role() RETURNS text LANGUAGE sql STABLE AS $$
      SELECT nullif(current_setting('request.jwt.claim.role',true),'')
    $$;
    CREATE TABLE public.regions(id uuid PRIMARY KEY DEFAULT gen_random_uuid());
    CREATE TABLE public.data_sources(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),name text UNIQUE NOT NULL,is_active boolean NOT NULL DEFAULT true);
    CREATE TABLE public.staff_profiles(user_id uuid PRIMARY KEY REFERENCES auth.users(id),is_active boolean NOT NULL DEFAULT true);
    CREATE TABLE public.roles(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),code text UNIQUE NOT NULL);
    CREATE TABLE public.staff_role_assignments(staff_id uuid REFERENCES public.staff_profiles(user_id),role_id uuid REFERENCES public.roles(id),PRIMARY KEY(staff_id,role_id));
    CREATE FUNCTION public.has_staff_role(p_codes text[]) RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO '' AS $$
      SELECT EXISTS(SELECT 1 FROM public.staff_profiles p JOIN public.staff_role_assignments a ON a.staff_id=p.user_id JOIN public.roles r ON r.id=a.role_id WHERE p.user_id=auth.uid() AND p.is_active AND r.code=ANY(p_codes))
    $$;
    CREATE TABLE storage.buckets(id text PRIMARY KEY,name text NOT NULL,public boolean NOT NULL,file_size_limit bigint,allowed_mime_types text[]);
    CREATE TABLE storage.objects(id uuid PRIMARY KEY DEFAULT gen_random_uuid(),bucket_id text NOT NULL,name text NOT NULL);
    ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;
    GRANT USAGE ON SCHEMA public,auth,storage TO anon,authenticated,service_role;
    GRANT EXECUTE ON FUNCTION auth.uid() TO anon,authenticated,service_role;
    GRANT EXECUTE ON FUNCTION auth.role() TO anon,authenticated,service_role;
    INSERT INTO auth.users(id) VALUES('${adminId}'),('${deniedId}');
    INSERT INTO auth.users(id) VALUES('${operatorId}');
    INSERT INTO public.staff_profiles(user_id) VALUES('${adminId}');
    INSERT INTO public.staff_profiles(user_id) VALUES('${operatorId}');
    INSERT INTO public.roles(code) VALUES('super_admin'),('report_verifier');
    INSERT INTO public.staff_role_assignments(staff_id,role_id) SELECT '${adminId}',id FROM public.roles WHERE code='super_admin';
    INSERT INTO public.staff_role_assignments(staff_id,role_id) SELECT '${operatorId}',id FROM public.roles WHERE code='report_verifier';
    INSERT INTO public.data_sources(name) VALUES('BMKG');
  `)

  await check('Read-only migration preflight verifies shared schema and role helper', async () => {
    const result = (await query(preflight))[0].sentinel_migration_preflight
    assert.deepEqual(result.missing_or_wrong_columns, [])
    assert.deepEqual(result.existing_public_sentinel_tables, [])
    assert.ok(result.referenced_id_keys.every(item => item.single_column_unique))
    assert.ok(result.required_staff_role_foreign_keys.every(item => item.exists))
    assert.equal(result.has_staff_role.returns_boolean, true)
    assert.equal(result.has_staff_role.security_definer, true)
    assert.equal(result.has_staff_role.empty_search_path, true)
    assert.equal(result.has_staff_role.authenticated_can_execute, true)
    assert.equal(result.sentinel_evidence_bucket_already_exists, false)
  })

  await db.exec(migration)
  await check('Read-only postflight verifies RLS tables and private evidence bucket', async () => {
    const result = (await query(postflight))[0].sentinel_migration_postflight
    assert.equal(result.all_nine_tables_exist_and_rls_enabled, true)
    assert.equal(result.authenticated_has_no_direct_write, true)
    assert.equal(result.anonymous_has_no_table_access, true)
    assert.equal(result.evidence_bucket.private, true)
    assert.equal(result.evidence_bucket.max_bytes, 5242880)
  })
  await check('Additive migration creates private TEST/official monitoring objects', async () => {
    const tableNames = (await query("SELECT tablename FROM pg_tables WHERE schemaname='public' AND tablename LIKE 'sentinel_%' ORDER BY tablename")).map(row => row.tablename)
    assert.deepEqual(tableNames, [
      'sentinel_calibrations','sentinel_case_reviews','sentinel_device_heartbeats','sentinel_device_registry',
      'sentinel_monitoring_cases','sentinel_observations','sentinel_registry_audit','sentinel_source_checks','sentinel_station_registry',
    ])
    assert.deepEqual((await query("SELECT public,file_size_limit,allowed_mime_types FROM storage.buckets WHERE id='sentinel-evidence'"))[0], {
      public: false, file_size_limit: 5242880, allowed_mime_types: ['image/jpeg','image/png'],
    })
  })

  await check('Guarded rollback removes only empty Sentinel objects; migration reapplies cleanly', async () => {
    await db.exec(rollback)
    assert.equal((await query("SELECT count(*)::int AS n FROM pg_tables WHERE schemaname='public' AND tablename LIKE 'sentinel_%'"))[0].n, 0)
    assert.equal((await query("SELECT count(*)::int AS n FROM storage.buckets WHERE id='sentinel-evidence'"))[0].n, 0)
    await db.exec(migration)
    assert.equal((await query("SELECT count(*)::int AS n FROM pg_tables WHERE schemaname='public' AND tablename LIKE 'sentinel_%'"))[0].n, 9)
  })

  let observationBaseline
  await check('New migration preflight is read-only and passes against compatible local schema', async () => {
    const result = (await query(casePreflight))[0].sentinel_staff_case_creation_preflight
    assert.equal(result.preflight_pass, true)
    assert.equal(result.duplicate_test_observation_groups, 0)
    assert.equal(result.conflicts.rpc_exists, false)
    assert.equal(result.conflicts.audit_table_exists, false)
    observationBaseline = result.existing_observations
  })
  await db.exec(caseMigration)
  await check('Additive staff case migration installs an isolated audit table and staff-only RPC', async () => {
    assert.equal((await query("SELECT count(*)::int AS n FROM pg_tables WHERE schemaname='public' AND tablename LIKE 'sentinel_%'"))[0].n, 10)
    assert.equal(await query("SELECT has_table_privilege('authenticated','public.sentinel_monitoring_cases','INSERT') AS allowed").then(rows => rows[0].allowed), false)
    assert.equal(await query("SELECT has_table_privilege('authenticated','public.sentinel_case_open_audit','INSERT') AS allowed").then(rows => rows[0].allowed), false)
    assert.equal(await query("SELECT has_function_privilege('anon','public.sentinel_open_test_case_from_observation(uuid)','EXECUTE') AS allowed").then(rows => rows[0].allowed), false)
    assert.equal(await query("SELECT has_function_privilege('authenticated','public.sentinel_open_test_case_from_observation(uuid)','EXECUTE') AS allowed").then(rows => rows[0].allowed), true)
    assert.equal((await query("SELECT count(*)::int AS n FROM pg_indexes WHERE schemaname='public' AND indexname='sentinel_one_test_case_per_observation_idx'"))[0].n, 1)
    assert.match(caseMigration, /FOR UPDATE/)
    const result = (await query(casePostflight))[0].sentinel_staff_case_creation_postflight
    assert.equal(result.postflight_pass, true)
    assert.equal(result.rpc.checks_session_and_staff_role, true)
    assert.equal(result.rpc.checks_test_observation_source, true)
    assert.equal(result.rpc.contains_public_alert_path, false)
    assert.deepEqual(result.existing_observations, observationBaseline)
  })
  await check('Empty additive rollback is safe and migration reapplies cleanly', async () => {
    await db.exec(caseRollback)
    assert.equal((await query("SELECT to_regclass('public.sentinel_case_open_audit') AS n"))[0].n, null)
    await db.exec(caseMigration)
  })

  await check('Anonymous and unassigned staff cannot read or write Sentinel rows', async () => {
    await setIdentity(null, 'anon')
    await assert.rejects(runAs('anon', () => query('SELECT * FROM public.sentinel_monitoring_cases')))
    await setIdentity(deniedId, 'authenticated')
    assert.equal(await runAs('authenticated', async () => (await query('SELECT count(*)::int AS n FROM public.sentinel_monitoring_cases'))[0].n), 0)
    assert.equal(await query("SELECT has_table_privilege('anon','public.sentinel_monitoring_cases','INSERT') AS can_insert" ).then(rows => rows[0].can_insert), false)
    assert.equal(await query("SELECT has_table_privilege('authenticated','public.sentinel_monitoring_cases','UPDATE') AS can_update").then(rows => rows[0].can_update), false)
  })

  let stationId, deviceId, deviceCode, deviceToken, sourceId, sourceCheckId, caseId
  await check('Super Admin provisions station/device; raw device token is returned once and only hash is stored', async () => {
    await setIdentity(adminId, 'authenticated')
    const station = await runAs('authenticated', () => query("SELECT * FROM public.sentinel_create_station('ST-TEST-01','Wadah Uji',NULL,NULL,'Laboratorium internal',NULL)"))
    stationId = station[0].station_id
    const device = await runAs('authenticated', () => query("SELECT * FROM public.sentinel_register_device($1,'DV-TEST-01','Kamera Uji',NULL)", [stationId]))
    deviceId = device[0].device_id; deviceCode = device[0].device_code; deviceToken = device[0].device_token
    assert.match(deviceToken, /^[0-9a-f]{64}$/)
    const stored = (await query('SELECT token_hash FROM public.sentinel_device_registry WHERE id=$1', [deviceId]))[0].token_hash
    assert.notEqual(stored, deviceToken)
    assert.equal(stored, (await query("SELECT encode(sha256(convert_to($1,'UTF8')),'hex') AS h", [deviceToken]))[0].h)
    assert.equal((await query("SELECT count(*)::int AS n FROM public.sentinel_registry_audit WHERE entity_id=$1", [deviceId]))[0].n, 1)
  })

  await check('Service-only heartbeat ingest is idempotent and rejects conflicting reuse', async () => {
    await setIdentity(null, 'service_role')
    const args = [deviceCode,deviceToken,eventId,new Date().toISOString(),'ONLINE',82,'test-build']
    const wrongToken = '0'.repeat(64) === deviceToken ? '1'.repeat(64) : '0'.repeat(64)
    const beforeUnauthorized = (await query('SELECT count(*)::int AS n FROM public.sentinel_device_heartbeats'))[0].n
    await assert.rejects(
      runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_heartbeat($1,$2,$3,$4,$5,$6,$7)', [deviceCode,wrongToken,eventId,new Date().toISOString(),'ONLINE',82,'test-build'])),
      /Invalid device credential/,
    )
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_device_heartbeats'))[0].n, beforeUnauthorized)
    const first = await runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_heartbeat($1,$2,$3,$4,$5,$6,$7)', args))
    const duplicate = await runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_heartbeat($1,$2,$3,$4,$5,$6,$7)', args))
    assert.equal(first[0].duplicate, false)
    assert.equal(duplicate[0].duplicate, true)
    await assert.rejects(runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_heartbeat($1,$2,$3,$4,$5,$6,$7)', [...args.slice(0,5),'20',args[6]])), /Idempotency key reused/)
    await setIdentity(null, 'authenticated')
    await assert.rejects(runAs('authenticated', () => query('SELECT * FROM public.sentinel_ingest_heartbeat($1,$2,$3,$4,$5,$6,$7)', args)), /permission denied for function/)
  })

  await check('TEST observation and internal case preserve quality mode and idempotency', async () => {
    await setIdentity(null, 'service_role')
    const args = [deviceCode,deviceToken,observationEventId,new Date().toISOString(),'WATER_LEVEL',null,null,'UNKNOWN',null,'Legacy fixture without accepted measurement',null,null,null,null,null,null,{}]
    const wrongToken = '0'.repeat(64) === deviceToken ? '1'.repeat(64) : '0'.repeat(64)
    const beforeUnauthorizedObservation = (await query('SELECT count(*)::int AS n FROM public.sentinel_observations'))[0].n
    const wrongObservationArgs = [...args]; wrongObservationArgs[1] = wrongToken
    await assert.rejects(
      runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)', wrongObservationArgs)),
      /Invalid device credential/,
    )
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_observations'))[0].n, beforeUnauthorizedObservation)
    const first = await runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)', args))
    const duplicate = await runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)', args))
    assert.equal(first[0].duplicate, false); assert.equal(duplicate[0].duplicate, true)
    const observationId = first[0].observation_id
    const beforeUnauthorizedCase = (await query('SELECT count(*)::int AS n FROM public.sentinel_monitoring_cases'))[0].n
    await assert.rejects(
      runAs('service_role', () => query("SELECT * FROM public.sentinel_open_case($1,$2,NULL,'OTHER_TEST','Invalid token test',NULL,'bad-token:event-0003')", [deviceCode,wrongToken])),
      /Invalid device credential/,
    )
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_monitoring_cases'))[0].n, beforeUnauthorizedCase)
    const opened = await runAs('service_role', () => query("SELECT * FROM public.sentinel_open_case($1,$2,$3,'OTHER_TEST','Periksa frame TEST','Kualitas gambar perlu diperiksa','obs:event-0002')", [deviceCode,deviceToken,observationId]))
    caseId = opened[0].case_id
    const row = (await query('SELECT case_origin,mode,visibility,case_status,case_version FROM public.sentinel_monitoring_cases WHERE id=$1',[caseId]))[0]
    assert.deepEqual(row,{case_origin:'DEVICE_TEST',mode:'TEST',visibility:'INTERNAL',case_status:'OPEN',case_version:1})
    assert.equal((await query("SELECT count(*)::int AS n FROM public.sentinel_monitoring_cases WHERE visibility <> 'INTERNAL'"))[0].n,0)
  })

  await check('Staff RPC rejects unauthorized and missing observations without writes', async () => {
    await setIdentity(deniedId, 'authenticated')
    await assert.rejects(runAs('authenticated', () => query('SELECT * FROM public.sentinel_open_test_case_from_observation($1)', [observationEventId])), /Forbidden/)
    await setIdentity(adminId, 'authenticated')
    await assert.rejects(runAs('authenticated', () => query("SELECT * FROM public.sentinel_open_test_case_from_observation('90000000-0000-4000-8000-000000000001')")), /TEST observation not found/)
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_case_open_audit'))[0].n, 0)
  })

  await check('Authorized staff creates one safe UNKNOWN TEST case with actor/provenance audit; rapid duplicate requests are idempotent', async () => {
    await setIdentity(null, 'service_role')
    const unknownArgs = [deviceCode,deviceToken,unknownObservationEventId,new Date().toISOString(),'CAMERA_FRAME',null,null,'UNKNOWN',null,'No physical measurement submitted',null,null,null,null,null,null,{}]
    const ingested = await runAs('service_role', () => query('SELECT * FROM public.sentinel_ingest_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)', unknownArgs))
    const observationId = ingested[0].observation_id
    await setIdentity(operatorId, 'authenticated')
    const attempts = await Promise.all(Array.from({ length: 4 }, () => runAs('authenticated', () => query('SELECT * FROM public.sentinel_open_test_case_from_observation($1)', [observationId]))))
    const returned = attempts.map(rows => rows[0])
    assert.equal(new Set(returned.map(row => row.case_id)).size, 1)
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_monitoring_cases WHERE observation_id=$1', [observationId]))[0].n, 1)
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_case_open_audit WHERE observation_id=$1', [observationId]))[0].n, 1)
    const opened = (await query('SELECT * FROM public.sentinel_monitoring_cases WHERE observation_id=$1', [observationId]))[0]
    assert.equal(opened.opened_by, operatorId)
    assert.equal(opened.finding_code, 'OBSERVATION_UNKNOWN')
    assert.match(opened.summary, /TEST only/)
    assert.equal(opened.mode, 'TEST')
    assert.equal(opened.case_origin, 'DEVICE_TEST')
    assert.match(opened.details, /No physical measurement/)
    const audit = (await query('SELECT * FROM public.sentinel_case_open_audit WHERE case_id=$1', [opened.id]))[0]
    assert.equal(audit.actor_id, operatorId)
    assert.equal(audit.observation_id, observationId)
    assert.equal(returned.filter(row => row.duplicate === false).length, 1)
    caseId = opened.id
  })

  await check('Official BMKG checks persist provenance and only stale/unavailable creates internal source cases', async () => {
    await setIdentity(null, 'service_role')
    sourceId = (await query("SELECT id FROM public.data_sources WHERE name='BMKG'"))[0].id
    const checkId = '20000000-0000-4000-8000-000000000001'
    const args = [sourceId,adminId,'weather_alerts',checkId,'UNAVAILABLE',null,null,null,null,new Date().toISOString(),null,'SOURCE_UNAVAILABLE']
    const recorded = await runAs('service_role', () => query('SELECT * FROM public.sentinel_record_source_check($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)', args))
    sourceCheckId = recorded[0].source_check_id
    const opened = await runAs('service_role', () => query("SELECT * FROM public.sentinel_open_source_case($1,$2,'SOURCE_UNAVAILABLE','BMKG feed tidak tersedia','Hanya tindak lanjut monitoring internal','src:event-0001')", [sourceId,sourceCheckId]))
    const sourceCase = (await query('SELECT case_origin,mode,visibility,station_id,case_status FROM public.sentinel_monitoring_cases WHERE id=$1',[opened[0].case_id]))[0]
    assert.deepEqual(sourceCase,{case_origin:'OFFICIAL_SOURCE',mode:'OFFICIAL',visibility:'INTERNAL',station_id:null,case_status:'OPEN'})
    await assert.rejects(runAs('service_role', () => query('SELECT * FROM public.sentinel_record_source_check($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)', [sourceId,adminId,'weather_alerts','20000000-0000-4000-8000-000000000002','UNAVAILABLE','https://example.com/fake',null,null,null,new Date().toISOString(),null,'SOURCE_UNAVAILABLE'])), /Invalid official source check/)
    assert.equal((await query('SELECT requested_by FROM public.sentinel_source_checks WHERE id=$1',[sourceCheckId]))[0].requested_by,adminId)
  })

  await check('Role-protected review records reason and audit atomically; stale version is rejected', async () => {
    await setIdentity(adminId, 'authenticated')
    const first = await runAs('authenticated', () => query("SELECT * FROM public.sentinel_review_case($1,1,'IN_REVIEW','Diperiksa operator untuk TEST',NULL)",[caseId]))
    assert.equal(first[0].case_version,2)
    await assert.rejects(runAs('authenticated', () => query("SELECT * FROM public.sentinel_review_case($1,1,'RESOLVED','Alasan konflik',NULL)",[caseId])), /Case version conflict/)
    const second = await runAs('authenticated', () => query("SELECT * FROM public.sentinel_review_case($1,2,'RESOLVED','Pengujian selesai; tetap TEST',NULL)",[caseId]))
    assert.equal(second[0].case_status,'RESOLVED')
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_case_reviews WHERE case_id=$1',[caseId]))[0].n,2)
    assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_registry_audit WHERE entity_id=$1',[deviceId]))[0].n,1)
    await setIdentity(deniedId, 'authenticated')
    await assert.rejects(runAs('authenticated', () => query("SELECT * FROM public.sentinel_review_case($1,3,'IN_REVIEW','Tidak boleh',NULL)",[caseId])), /Forbidden/)
  })

  await check('Shared station status reader is role-gated and derives ONLINE from fresh heartbeat', async () => {
    await setIdentity(adminId, 'authenticated')
    const rows = await runAs('authenticated', () => query('SELECT * FROM public.sentinel_station_dashboard()'))
    assert.equal(rows.length,1); assert.equal(rows[0].health_status,'ONLINE')
    await setIdentity(deniedId, 'authenticated')
    await assert.rejects(runAs('authenticated', () => query('SELECT * FROM public.sentinel_station_dashboard()')), /Forbidden/)
  })

  const legacyCalibrationId = '50000000-0000-4000-8000-000000000001'
  await check('P4 preflight reports and blocks legacy INVALID without rewriting history', async () => {
    await setIdentity(null,'service_role')
    const event='50000000-0000-4000-8000-000000000002'
    const args=[deviceCode,deviceToken,event,new Date().toISOString(),'WATER_LEVEL',null,null,'INVALID',null,'Legacy rejected row',null,null,null,null,null,null,{}]
    await runAs('service_role',()=>query('SELECT * FROM public.sentinel_ingest_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)',args))
    const before=(await query(p4Preflight))[0].p4_preflight.historical_conflicts
    assert.equal(Number(before.legacy_invalid_rows),1)
    assert.equal(Number(before.quality_distribution.INVALID),1)
    const targeted=(await query(p4HistoricalQuality))[0].p4_c4_historical_quality
    assert.equal(Number(targeted.legacy_invalid_rows),1)
    assert.equal(targeted.migration_zero_history_path.requires_legacy_invalid_zero,false)
    await assert.rejects(db.exec(p4Migration),/legacy INVALID observations require separately approved historical reconciliation/)
    await db.exec('ROLLBACK')
    await query('DELETE FROM public.sentinel_observations WHERE event_id=$1',[event])
  })

  await check('P4 distinguishes verified and unverifiable historical VALID_TEST and blocks both pending approval', async () => {
    await query(`INSERT INTO public.sentinel_calibrations(id,station_id,calibration_version,configuration,mode)
      VALUES($1,$2,'TEST-CAL-LEGACY','{}'::jsonb,'TEST')`,[legacyCalibrationId,stationId])
    await setIdentity(null,'service_role')
    const verifiedEvent='50000000-0000-4000-8000-000000000003'
    const verified=[deviceCode,deviceToken,verifiedEvent,new Date().toISOString(),'WATER_LEVEL',10,'cm','VALID_TEST',1,'Legacy verified calibration',legacyCalibrationId,null,null,null,null,null,{}]
    await runAs('service_role',()=>query('SELECT * FROM public.sentinel_ingest_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)',verified))
    let before=(await query(p4Preflight))[0].p4_preflight.historical_conflicts
    assert.equal(Number(before.historical_valid_test_rows),1)
    assert.equal(Number(before.historical_valid_test_verifiable_calibration),1)
    assert.equal(Number(before.historical_valid_test_unverifiable_calibration),0)
    let targeted=(await query(p4HistoricalQuality))[0].p4_c4_historical_quality
    assert.equal(Number(targeted.historical_valid_test_verifiable_calibration),1)
    assert.equal(Number(targeted.historical_valid_test_unverifiable_calibration),0)
    await assert.rejects(db.exec(p4Migration),/verified historical VALID_TEST observations require separately approved calibration-version backfill/)
    await db.exec('ROLLBACK')
    await query('DELETE FROM public.sentinel_observations WHERE event_id=$1',[verifiedEvent])

    const unknownEvent='50000000-0000-4000-8000-000000000004'
    const unknown=[deviceCode,deviceToken,unknownEvent,new Date().toISOString(),'WATER_LEVEL',11,'cm','VALID_TEST',1,'Legacy unknown calibration',null,null,null,null,null,null,{}]
    await runAs('service_role',()=>query('SELECT * FROM public.sentinel_ingest_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17)',unknown))
    before=(await query(p4Preflight))[0].p4_preflight.historical_conflicts
    assert.equal(Number(before.historical_valid_test_rows),1)
    assert.equal(Number(before.historical_valid_test_verifiable_calibration),0)
    assert.equal(Number(before.historical_valid_test_unverifiable_calibration),1)
    targeted=(await query(p4HistoricalQuality))[0].p4_c4_historical_quality
    assert.equal(Number(targeted.historical_valid_test_verifiable_calibration),0)
    assert.equal(Number(targeted.historical_valid_test_unverifiable_calibration),1)
    await assert.rejects(db.exec(p4Migration),/historical VALID_TEST observations have unverifiable calibration provenance/)
    await db.exec('ROLLBACK')
    await query('DELETE FROM public.sentinel_observations WHERE event_id=$1',[unknownEvent])
  })

  await check('P4 extension enforces P3 quality separation, configurable freshness and private evidence metadata', async () => {
    const before=(await query(p4Preflight))[0].p4_preflight
    assert.equal(before.base_objects.observations,true)
    assert.equal(before.base_objects.private_bucket,true)
    assert.equal(before.base_objects.evidence_bucket_contract,true)
    assert.equal(before.base_objects.evidence_staff_read_policy,true)
    assert.equal(before.base_objects.sensitive_base_rls,true)
    assert.equal(before.extension_conflicts.evidence_metadata_exists,false)
    assert.equal(Number(before.historical_conflicts.rejected_rows_with_measurement),0)
    assert.equal(Number(before.historical_conflicts.valid_rows_without_calibration),0)
    assert.equal(Number(before.historical_conflicts.legacy_invalid_rows),0)
    assert.equal(Number(before.historical_conflicts.historical_valid_test_rows),0)
    await db.exec(p4Migration)
    assert.equal((await query("SELECT count(*)::int AS n FROM pg_tables WHERE schemaname='public' AND tablename='sentinel_evidence_metadata'"))[0].n,1)
    const result=(await query(p4Postflight))[0].p4_postflight
    assert.equal(result.evidence_metadata_rls,true)
    assert.equal(result.anon_observation_read,false)
    assert.equal(result.anon_evidence_metadata_read,false)
    assert.equal(result.authenticated_direct_observation_write,false)
    assert.equal(result.ingest_rpc_service_only.anon,false)
    assert.equal(result.ingest_rpc_service_only.authenticated,false)
    assert.equal(result.ingest_rpc_service_only.service_role,true)
    assert.equal(result.heartbeat_rpc_service_only.anon,false)
    assert.equal(result.heartbeat_rpc_service_only.authenticated,false)
    assert.equal(result.heartbeat_rpc_service_only.service_role,true)
    assert.equal(result.dashboard_authenticated_only.anon,false)
    assert.equal(result.dashboard_authenticated_only.authenticated,true)
    assert.equal(result.dashboard_authenticated_only.service_role,false)
    assert.equal(result.evidence_bucket_contract,true)
    assert.equal(result.evidence_storage_read_policy,true)
    assert.equal(result.staff_case_quality_contract,true)
    assert.equal(Number(result.legacy_invalid_rows),0)
    assert.equal(Number(result.valid_test_calibration_mismatch),0)
    assert.equal(Number(result.invalid_measurements),0)
    assert.match(p4Rollback,/WHEN 'INVALID'/)
    assert.doesNotMatch(p4Rollback,/WHEN 'LOW_CONFIDENCE'/)
  })

  await check('New VALID_TEST requires matching TEST calibration version', async () => {
    await setIdentity(null,'service_role')
    const common=[deviceCode,deviceToken,'50000000-0000-4000-8000-000000000005',new Date().toISOString(),'WATER_LEVEL',12,'cm','VALID_TEST',1,'New calibrated TEST']
    await assert.rejects(runAs('service_role',()=>query(
      'SELECT * FROM public.sentinel_ingest_rekanvision_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21)',
      [...common,null,'TEST-SETUP-1',null,null,null,null,null,null,null,null,{fixture:'SIMULATED_TEST'}]
    )),/Invalid RekanVision TEST observation/)
    const mismatch=[...common]; mismatch[2]='50000000-0000-4000-8000-000000000006'
    await assert.rejects(runAs('service_role',()=>query(
      'SELECT * FROM public.sentinel_ingest_rekanvision_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21)',
      [...mismatch,legacyCalibrationId,'TEST-SETUP-1','TEST-CAL-WRONG',null,null,null,null,null,null,null,{fixture:'SIMULATED_TEST'}]
    )),/Calibration does not belong to station or version differs/)
    const valid=[...common]; valid[2]='50000000-0000-4000-8000-000000000007'
    const accepted=await runAs('service_role',()=>query(
      'SELECT * FROM public.sentinel_ingest_rekanvision_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21)',
      [...valid,legacyCalibrationId,'TEST-SETUP-1','TEST-CAL-LEGACY',null,null,null,null,null,null,null,{fixture:'SIMULATED_TEST'}]
    ))
    assert.equal(accepted[0].duplicate,false)
  })

  await check('P4 conflicting duplicate observation provenance is rejected', async () => {
    await setIdentity(null,'service_role')
    const event='40000000-0000-4000-8000-000000000001'
    const args=[deviceCode,deviceToken,event,new Date().toISOString(),'CAMERA_FRAME',null,null,'UNKNOWN',null,'Provenance idempotency',null,'TEST-SETUP-1',null,null,null,'source-record-a','https://example.test/a','SIMULATED_TEST',new Date().toISOString(),null,{fixture:'SIMULATED_TEST'}]
    await runAs('service_role',()=>query(
      'SELECT * FROM public.sentinel_ingest_rekanvision_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21)',args))
    const conflicting=[...args]; conflicting[15]='source-record-b'
    await assert.rejects(runAs('service_role',()=>query(
      'SELECT * FROM public.sentinel_ingest_rekanvision_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21)',conflicting)),/Idempotency key reused/)
  })

  await check('P4 rejects accepted measurements for LOW_CONFIDENCE, UNREADABLE and INVALID_CALIBRATION', async () => {
    await setIdentity(null,'service_role')
    const rejectedObservations=[]
    for (const [index,quality] of ['LOW_CONFIDENCE','UNREADABLE','INVALID_CALIBRATION'].entries()) {
      const event=`30000000-0000-4000-8000-00000000000${index+1}`
      const common=[deviceCode,deviceToken,event,new Date().toISOString(),'WATER_LEVEL']
      await assert.rejects(runAs('service_role',()=>query(
        'SELECT * FROM public.sentinel_ingest_rekanvision_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21)',
        [...common,4.25,'cm',quality,null,quality,null,'TEST-SETUP-1','TEST-CAL-1',4.25,'cm',null,null,null,null,null,{fixture:'SIMULATED_TEST'}]
      )),/Invalid RekanVision TEST observation/)
      const accepted=await runAs('service_role',()=>query(
        'SELECT * FROM public.sentinel_ingest_rekanvision_observation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21)',
        [...common,null,null,quality,null,quality,null,'TEST-SETUP-1','TEST-CAL-1',4.25,'cm',null,null,null,null,null,{fixture:'SIMULATED_TEST'}]
      ))
      assert.equal(accepted[0].duplicate,false)
      rejectedObservations.push({quality,observationId:accepted[0].observation_id})
    }
    assert.equal((await query("SELECT count(*)::int AS n FROM public.sentinel_observations WHERE quality_status<>'VALID_TEST' AND measured_value IS NOT NULL"))[0].n,0)
    await setIdentity(deniedId,'authenticated')
    await assert.rejects(runAs('authenticated',()=>query(
      'SELECT * FROM public.sentinel_open_test_case_from_observation($1)',[rejectedObservations[0].observationId]
    )),/Forbidden/)
    await setIdentity(operatorId,'authenticated')
    for (const item of rejectedObservations) {
      const first=await runAs('authenticated',()=>query('SELECT * FROM public.sentinel_open_test_case_from_observation($1)',[item.observationId]))
      const duplicate=await runAs('authenticated',()=>query('SELECT * FROM public.sentinel_open_test_case_from_observation($1)',[item.observationId]))
      assert.equal(first[0].duplicate,false)
      assert.equal(duplicate[0].duplicate,true)
      assert.equal(first[0].case_id,duplicate[0].case_id)
      assert.equal(first[0].finding_code,'OBSERVATION_INVALID')
      const stored=(await query('SELECT mode,visibility,observation_id FROM public.sentinel_monitoring_cases WHERE id=$1',[first[0].case_id]))[0]
      assert.deepEqual(stored,{mode:'TEST',visibility:'INTERNAL',observation_id:item.observationId})
      assert.equal((await query('SELECT count(*)::int AS n FROM public.sentinel_case_open_audit WHERE case_id=$1',[first[0].case_id]))[0].n,1)
    }
    assert.doesNotMatch(p4Migration,/INSERT INTO public\.(disaster_events|notifications|disaster_alerts)/i)
  })

  await check('Guarded rollback refuses to discard Sentinel records', async () => {
    await assert.rejects(db.exec(caseRollback), /audit rows exist/)
    await db.exec('ROLLBACK')
    await assert.rejects(db.exec(rollback), /Sentinel rollback refused/)
    await db.exec('ROLLBACK')
    assert.ok((await query('SELECT count(*)::int AS n FROM public.sentinel_monitoring_cases'))[0].n>=6)
  })

  console.log(`Sentinel local database contract: ${checks.length}/${checks.length} PASS; no Cloud requests.`)
} finally {
  await db.close()
}
