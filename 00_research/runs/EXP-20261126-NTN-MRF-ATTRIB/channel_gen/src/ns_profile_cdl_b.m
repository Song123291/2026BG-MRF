% identity_group: EST

function P = ns_profile_cdl_b()
%NS_PROFILE_CDL_B  NTN-CDL-B reference profile, TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2 (p89).
%
%   P.cluster_delay_norm : normalised cluster delays (table column 2)
%   P.cluster_power_db   : cluster powers in dB (table column 3)
%   P.aod_az_deg         : cluster AOD azimuth (table column 4)
%   P.aoa_az_deg         : cluster AOA azimuth (table column 5)
%   P.zod_deg            : cluster ZOD (table column 6)
%   P.zoa_deg            : cluster ZOA (table column 7)
%   P.per_cluster        : cASD, cASA, cZSD, cZSA, XPR (dB)
%
%   The numbers are transcribed verbatim from the standard table; they are
%   NOT re-derived from any previous project round. The table was read from
%   the PDF text layer and confirmed against the rasterised page (see
%   docs/SOURCES.md).
%
%   Reference elevation angle of this profile: 50 deg.

P = struct();
P.profile_id  = 'NTN-CDL-B';
P.reference_elevation_deg = 50;

P.cluster_delay_norm = [0; 0.7249; 0.7410; 5.7392];
P.cluster_power_db   = [0; -1.973; -4.332; -11.914];
P.aod_az_deg         = [0; 0; 0; 0];
P.aoa_az_deg         = [-174.6; 144.9; -119.8; -88.8];
P.zod_deg            = [140; 140; 140; 140];
P.zoa_deg            = [42.2; 63.4; 89.7; 174.1];

P.per_cluster = struct('c_asd_deg', 0, 'c_asa_deg', 15, ...
                       'c_zsd_deg', 0,  'c_zsa_deg', 7, ...
                       'xpr_db', 10);

P.source = 'TR 38.811 V15.4.0 Sec.6.9.1 Table 6.9.1-2 (printed p89)';
end
