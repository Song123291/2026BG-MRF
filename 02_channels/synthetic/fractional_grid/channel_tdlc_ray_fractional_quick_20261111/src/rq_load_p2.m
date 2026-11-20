function P=rq_load_p2(C)
% RQ_LOAD_P2 -- read the ray parameters of the frozen P2 case.
%
% READ ONLY.  Nothing is written into the source round.
%
% THE FIELDS THAT ARE USED, AND WHY:
%   g_ray  (24 x 20, complex)  the per-ray complex gain: sqrt(P_ray) times
%                                the initial phase.  This is the FIXED
%                                in-frame amplitude and phase of a ray.
%   l_n    (24 x 1, integer)    the INTEGER delay cell of every cluster
%                                (the source round's integer-delay
%                                approximation, kept unchanged here).
%   nu_res (24 x 20, real)      the CONTINUOUS residual Doppler of every
%                                ray, AFTER the ideal compensation of the
%                                public satellite shift.  THIS IS THE FIELD
%                                THAT IS USED; the integerised k_nm is NOT
%                                used as a physical frequency.
%   case_info                   the grid, the Doppler scale and the public
%                                shift of the case.
assert(exist(C.source_mat,'file')==2,'RQ:LOAD:NOMAT', ...
    'the source MAT file is missing: %s',C.source_mat);
S=load(C.source_mat);
assert(isfield(S,'case_data'),'RQ:LOAD:FIELDS','the MAT file has no case_data');
d=S.case_data;
c=d.case_info;
assert(strcmp(c.name,C.case_name),'RQ:LOAD:CASE','the source case is %s, not %s',c.name,C.case_name);

% ---- the frozen parameters must be exactly the ones of this round -------
assert(c.N==C.N && c.M==C.M,'RQ:LOAD:GRID','the grid of the source case differs');
assert(c.df_hz==C.df_hz,'RQ:LOAD:DF','the subcarrier spacing differs');
assert(c.fc_hz==C.fc_hz,'RQ:LOAD:FC','the carrier differs');
assert(c.v_UE_kmh==C.v_UE_kmh,'RQ:LOAD:V','the terminal speed differs');
assert(abs(c.dnu_hz-C.dnu_hz)<1e-12,'RQ:LOAD:DNU','the Doppler cell differs');
assert(abs(c.dtau_s-C.dtau_s)<1e-18,'RQ:LOAD:DTAU','the delay cell differs');
assert(abs(c.fd_hz-C.fd_hz)<1e-6,'RQ:LOAD:FD','the Doppler scale differs');
assert(abs(c.f_sat_hz-C.f_sat_hz)<1e-3,'RQ:LOAD:FSAT', ...
    'the public satellite shift differs by %.6f Hz',c.f_sat_hz-C.f_sat_hz);
assert(d.G.n_clusters==C.n_clusters && d.G.n_rays==C.n_rays,'RQ:LOAD:RAYS', ...
    'the source has %d clusters x %d rays',d.G.n_clusters,d.G.n_rays);

% ---- the ray parameters --------------------------------------------------
P=struct();
P.case_info=c;
P.g_ray=d.g_ray;
P.l_n=d.l_n(:);
P.nu_res=d.nu_res;
P.nu_local=d.nu_local;
P.nu_total=d.nu_total;
P.k_nm=d.k_nm;                    % kept for the record only, NEVER as a frequency
P.tau_ns=d.tau_ns(:);
P.f_sat_hz=d.f_sat_hz;
P.nu_res_over_dnu=P.nu_res/C.dnu_hz;
P.frac_offgrid=P.nu_res_over_dnu-round(P.nu_res_over_dnu);
P.H_native=d.H_native;           % the frozen integer-DD channel, for the record
P.H_centred=d.H_centred;
P.G=d.G;
P.C=d.C;
P.identity=d.identity;

% ---- the invariants that must hold before the model is built -------------
assert(size(P.g_ray,1)==C.n_clusters && size(P.g_ray,2)==C.n_rays,'RQ:LOAD:GSHAPE', ...
    'the ray gain array has the wrong shape');
assert(all(P.l_n==fix(P.l_n)) && all(P.l_n>=0) && all(P.l_n<C.M),'RQ:LOAD:LINT', ...
    'the delay cells are not integers inside the grid');
assert(abs(sum(abs(P.g_ray(:)).^2)-1)<1e-12,'RQ:LOAD:GPWR', ...
    'the ray powers do not sum to one');
assert(max(abs(P.nu_res(:)))<=C.fd_hz+1e-6,'RQ:LOAD:NUBIG', ...
    'a ray Doppler exceeds the registered maximum');
assert(max(abs(P.nu_res(:)))<C.dnu_hz*floor(C.N/2),'RQ:LOAD:ALIAS', ...
    'a ray Doppler would alias on the Doppler axis');
end
