#!/usr/bin/env python
# BUILD THE FAMILY-2 CHANNEL CONFIG FROM THE FROZEN ONE.
#
# The ONLY changes are REGISTERED SCENARIO PARAMETERS:
#   * the environment scenario table   : Dense Urban NLOS (Table 6.7.2-2a) -> Urban NLOS (Table 6.7.2-4a)
#   * the elevation column             : 50 deg -> 30 deg
#   * the seed prefixes                : fresh, disjoint from every registered range
#   * the link-budget scenario entries : Table 6.6.2-2 (urban scenario) at 30 deg
# The generator's MATHEMATICS IS NOT TOUCHED: the source tree is a bit-identical copy.
#
# Usage: build_family2_config.py <frozen_round_dir> <out_config.json> <out_seeds.csv>
import json, sys, collections, csv, io, os

frozen, out_cfg, out_seeds = sys.argv[1], sys.argv[2], sys.argv[3]
cfg = json.load(open(os.path.join(frozen, 'protocol', 'CONFIG.json'), encoding='utf-8'),
                object_pairs_hook=collections.OrderedDict)

def setp(d, key, **kw):
    d[key].update(kw)

# ---- 1. the round -------------------------------------------------------
cfg['round']['name'] = 'NTN_SCENARIO_CHANNEL_FAMILY2_URBAN_NLOS_30DEG_20261121'
cfg['round']['created'] = '2026-11-21'
cfg['round']['family'] = collections.OrderedDict([
    ('id', 'FAMILY2'),
    ('family1', 'Dense Urban NLOS / S band / 50 deg (TR 38.811 Table 6.7.2-2a, p64) -- the family of EXP-20261112-NTN-SCENARIO and of all six NTN rounds'),
    ('family2', 'Urban NLOS / S band / 30 deg (TR 38.811 Table 6.7.2-4a, p71) -- THIS round'),
    ('recipe', 'TR 38.811 V15.4.0 Sec.6.9.1 (p88): "Depending on the frequency band, environment scenario, and elevation angle of the intended link level simulations, suitable DS, ASA, ZSA, and Rician K-factor in case of LOS, can be determined from the channel model parameters in Section 6.7.2."'),
    ('profile_unchanged', 'NTN-CDL-B (Table 6.9.1-2, p89): the CDL profile is the SHAPE; the scenario supplies the DS/ASA/ZSA targets it is scaled to.'),
    ('math_unchanged', 'the generator source tree is a BIT-IDENTICAL copy of 项目迁移/experiments/NTN_SCENARIO_CHANNEL_IMPLEMENTATION_20261112; gate G1 reproduces that round\'s 40 case files bit for bit with the family-1 configuration.'),
])

# ---- 2. geometry: the elevation ----------------------------------------
setp(cfg['geometry'], 'elevation_deg',
     value=30, expr='30', **{'class': 'standard_reference'},
     source='TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71): the 30 deg reference elevation column of the URBAN Scenario (NLOS) at S band. (The family-1 round used the Dense Urban NLOS table 6.7.2-2a at its 50 deg column.)')

# ---- 3. scenario: the three log-normal targets -------------------------
setp(cfg['scenario'], 'ds_log_mean', value=-7.75, expr='-7.75', **{'class': 'standard_reference'},
     source='TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-8a/4a family, Table 6.7.2-4a (p71), Urban NLOS at S band, 30 deg column: log10(DS/1s) median. VERIFIED by rasterised page image (2400 px).')
setp(cfg['scenario'], 'ds_log_std', value=0.84, expr='0.84', **{'class': 'standard_reference'},
     source='TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71), Urban NLOS at S band, 30 deg column: log10(DS/1s) standard deviation. VERIFIED by rasterised page image (2400 px).')
setp(cfg['scenario'], 'ds_target_s', value=None,
     expr='10^(ds_log_mean)',
     source='TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71): the log-median DS of the Urban NLOS scenario at S band, 30 deg elevation; the NTN-CDL-B profile is scaled to it (Sec.6.9.1 + TR 38.901 Sec.7.7.3).')
setp(cfg['scenario'], 'asa_target_deg', value=None,
     expr='10^(0.52)',
     source='TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71): log-mean of the azimuth angular spread, Urban NLOS at S band, 30 deg. VERIFIED by rasterised page image.')
setp(cfg['scenario'], 'zsa_target_deg', value=None,
     expr='10^(1.03)',
     source='TR 38.811 V15.4.0 Sec.6.7.2 Table 6.7.2-4a (p71): log-mean of the zenith angular spread, Urban NLOS at S band, 30 deg. VERIFIED by rasterised page image.')
cfg['scenario']['n_clusters_note'] = ('The 4-cluster NTN-CDL-B profile is a fixed shape (Table 6.9.1-2, p89). '
    'The scenario distribution in Table 6.7.2-4a supplies the DS/ASA/ZSA targets only; this round does NOT draw a '
    'joint large-scale random realisation. The scenario table\'s own N (number of clusters) and the per-cluster '
    'C_DS/C_ASA/C_ZSA of the SCENARIO model are NOT used: the LINK-LEVEL profile carries them.')

# ---- 4. the common Doppler and the geometry follow the elevation -------
setp(cfg['common_doppler'], 'f_sat_hz',
     source='TR 38.811 V15.4.0 Sec.5.3.4.3 (p34-35) satellite-motion Doppler for the registered reference geometry (R, h, V, elevation). The elevation is 30 deg in this round (the family-1 round used 50 deg): the closed form gives 39930.119129 Hz instead of 29637.220476 Hz.')

# ---- 5. the seeds: fresh prefixes --------------------------------------
setp(cfg['seeds'], 'main_base', value=612022001, expr='612022001', **{'class': 'system_design'},
     source='Fresh prefix for the SECOND channel family. Intersection with every registered consumed range checked in protocol/SEEDS.csv.')
setp(cfg['seeds'], 'short_base', value=612023001, expr='612023001', **{'class': 'system_design'})
setp(cfg['seeds'], 'noise_base', value=612024001, expr='612024001', **{'class': 'system_design'})

# ---- 6. the link budget entries that belong to the scenario ------------
setp(cfg['link_budget'], 'clutter_loss_db', value=29.0, expr='29.0', **{'class': 'standard_reference'},
     source='TR 38.811 V15.4.0 Sec.6.6.2 Table 6.6.2-2 (p50), URBAN scenario, S band, NLOS, 30 deg: CL = 29.0 dB. (The family-1 round used Table 6.6.2-1, dense urban, S band, NLOS, 50 deg: CL = 26.8 dB.)')
setp(cfg['link_budget'], 'shadow_fading_db', value=6, expr='6', **{'class': 'standard_reference'},
     source='TR 38.811 V15.4.0 Sec.6.6.2 Table 6.6.2-2 (p50), URBAN scenario, S band, NLOS, 30 deg: sigma_SF = 6 dB (a distribution parameter, not a margin).')
setp(cfg['link_budget'], 'shadow_fading_db_los', value=4, expr='4', **{'class': 'standard_reference'},
     source='TR 38.811 V15.4.0 Sec.6.6.2 Table 6.6.2-2 (p50), URBAN scenario, S band, LOS, 30 deg: sigma_SF = 4 dB (reference only; this round is NLOS).')
setp(cfg['link_budget'], 'los_probability_dense_urban_50deg', value=0.493, expr='0.493', **{'class': 'standard_reference'},
     source='TR 38.811 V15.4.0 Sec.6.6.1 Table 6.6.1-1 (p48): URBAN scenario LOS probability at 30 deg elevation = 49.3%. THE KEY NAME IS THE FROZEN GENERATOR\'s SCHEMA (ns_config.m maps it by that name, and renaming the key would change the generator\'s identity and break the bit-for-bit fidelity gate G1): the KEY NAME IS LEGACY, the VALUE is the Urban/30 deg entry.')
cfg['link_budget']['_key_name_legacy_note'] = ('The key "los_probability_dense_urban_50deg" is the frozen generator\'s schema name. '
    'In THIS round it carries the URBAN scenario / 30 deg value (0.493, Table 6.6.1-1 p48). The key is NOT renamed because '
    'ns_config.m reads it by that exact name and a rename would change the generator\'s identity, invalidating gate G1.')

with open(out_cfg, 'w', encoding='utf-8', newline='\n') as f:
    json.dump(cfg, f, ensure_ascii=False, indent=2)
    f.write('\n')

# ---- the seed registry --------------------------------------------------
with open(out_seeds, 'w', encoding='utf-8', newline='') as f:
    w = csv.writer(f, lineterminator='\n')
    w.writerow(['registry_entry','kind','range_start','range_end','count','source','intends_this_round','note'])
    src = open(os.path.join(frozen, 'protocol', 'SEEDS.csv'), encoding='utf-8').read().split('\n')
    for line in src[1:]:
        if not line.strip():
            continue
        parts = line.split(',')
        if parts[0] == 'THIS_ROUND_MAIN':
            w.writerow(['FAMILY2_MAIN','this_round','612022001','612022016','16',
                        'this round: the 16 main physical conditions of the SECOND channel family','this',
                        'fresh prefix; seeds 1-6 are reused by the speed and DS sensitivity cases'])
            continue
        if parts[0] == 'THIS_ROUND_SHORT':
            w.writerow(['FAMILY2_SHORT','this_round','612023001','612023512','512',
                        'this round: 512 short records for the PDP and power statistics','this','short-record seeds'])
            continue
        if parts[0] == 'THIS_ROUND_NOISE':
            w.writerow(['FAMILY2_NOISE','this_round','612024001','612024004','4',
                        'this round: noise diagnostics on the first registered main case','this','noise bases'])
            continue
        w.writerow(parts)
print('WROTE', out_cfg)
print('WROTE', out_seeds)
