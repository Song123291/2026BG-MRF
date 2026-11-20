function [FE, FE_summary] = jc_feasibility(C, A, tau_ns, opts)
% JC_FEASIBILITY  THE PHYSICAL FEASIBILITY CHECK, DONE BEFORE ANY COMPLEX
% CHANNEL EXISTS.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% FOR EVERY CLUSTER AND EVERY CANDIDATE CONFIGURATION IT REPORTS
%   - the geometric size of the scattering region and its source,
%   - the power-weighted standard deviation of the CONTINUOUS delay and the
%     interval that carries 99 % of the power,
%   - the continuous angle range and the continuous Doppler range,
%   - the number of delay cells and of Doppler cells the cluster covers,
%   - whether the ORIGINAL interior empty delay columns are covered by a
%     physical path,
%   - the resolvability verdict,
%   - the bandwidth and the M/N/df cost of the alternative configuration.

if nargin < 4 || isempty(opts), opts = struct(); end
if ~isfield(opts,'c_ds_ns'), opts.c_ds_ns = C.c_ds_ns; end
if ~isfield(opts,'phi_v_deg'), opts.phi_v_deg = C.phi_v_deg; end
if ~isfield(opts,'alt'), opts.alt = struct('M',C.alt_M,'N',C.alt_N,'df_hz',C.alt_df_hz); end

ncl = A.n_taps;  nr = A.n_rays;
fd = C.fd_hz;  c0 = C.c0_mps;

% the candidate configurations
cfg = {};
cfg{1} = struct('name','MAIN','M',C.M,'N',C.N,'df_hz',C.df_hz, ...
    'c_ds_ns',opts.c_ds_ns,'c_ds_source',C.c_ds_source,'role','the main (task fixed) grid');
cfg{2} = struct('name','ALT','M',opts.alt.M,'N',opts.alt.N,'df_hz',opts.alt.df_hz, ...
    'c_ds_ns',opts.c_ds_ns,'c_ds_source',C.c_ds_source,'role','the costed alternative grid');
cfg{3} = struct('name','MAIN_UMA_NLOS','M',C.M,'N',C.N,'df_hz',C.df_hz, ...
    'c_ds_ns',C.c_ds_uma_nlos_ns,'c_ds_source',C.c_ds_uma_source, ...
    'role','the sensitivity on the intra-cluster delay spread (UMa NLOS, terrestrial)');

% THE ORIGINAL INTERIOR EMPTY DELAY COLUMNS: THE COLUMNS BETWEEN THE FIRST
% AND THE LAST OCCUPIED ONE OF THE ORIGINAL QUANTISED PDP THAT NO TAP
% REACHES (THE MAIN GRID, THE TAP WEIGHTS).
dtau_main_ns = 1/(C.M*C.df_hz)*1e9;
orig_cells = unique(round(tau_ns/dtau_main_ns));
interior_empty = [];
if numel(orig_cells)>1
    interior_empty = setdiff((orig_cells(1):orig_cells(end)).', orig_cells);
end

rows = cell(0,1);
for ic = 1:numel(cfg)
    g = cfg{ic};
    dtau_ns = 1/(g.M*g.df_hz)*1e9;
    dnu_hz = g.df_hz/g.N;
    for n = 1:ncl
        [rel, w] = local_ray(A,n,g.c_ds_ns);
        d = tau_ns(n) + rel;
        sw = sum(w);
        mu = sum(w.*d)/sw;
        sd = sqrt(sum(w.*(d-mu).^2)/sw);
        [p99lo,p99hi] = local_window99(d,w);
        [amin,amax,zmin,zmax,numin,numax] = local_angles(A,n,fd,opts.phi_v_deg);
        cells = unique(round(d/dtau_ns));
        ncell = numel(cells);
        ndop = round((numax-numin)/dnu_hz)+1;
        % the coverage of the original interior empty columns
        n_cov = 0;
        for k = 1:numel(interior_empty)
            if any(round(d/dtau_ns)==interior_empty(k)), n_cov = n_cov+1; end
        end
        covered = sprintf('%d of %d', n_cov, numel(interior_empty));
        resolvable = (sd > dtau_ns/2);
        cost_M = g.M;  cost_df = g.df_hz;  cost_B = g.M*g.df_hz;
        if ~resolvable
            cost_df = 1/(g.M*sd*1e-9);        % the price of that delay resolution
            cost_B = g.M*cost_df;
        end
        rows{end+1} = {g.name, g.role, n, g.c_ds_ns, g.c_ds_source, ...
            c0*2*g.c_ds_ns*1e-9, sd, p99lo, p99hi, amin, amax, zmin, zmax, numin, numax, ...
            ncell, ndop, covered, resolvable, dtau_ns, dnu_hz, ...
            g.M, g.N, cost_df, cost_B, g.df_hz, sd/dtau_ns}; %#ok<AGROW>
    end
end
FE = rows;

% ---- the summary rows (one per configuration) ---------------------------------
summary = cell(0,1);
for ic = 1:numel(cfg)
    g = cfg{ic};
    dtau_ns = 1/(g.M*g.df_hz)*1e9;
    dnu_hz = g.df_hz/g.N;
    sd = 0;  allcells = [];
    for n = 1:ncl
        [rel,w] = local_ray(A,n,g.c_ds_ns);
        d = tau_ns(n) + rel;
        sw = sum(w);
        mu = sum(w.*d)/sw;
        sd = max(sd, sqrt(sum(w.*(d-mu).^2)/sw));
        allcells = [allcells; round(d/dtau_ns)]; %#ok<AGROW>
    end
    ncell = numel(unique(allcells));
    % THE PRICE OF RESOLVING THE WORST CLUSTER'S SPREAD OVER THE WHOLE SPAN:
    % THE DELAY CELL MUST BE BELOW THE SPREAD AND THE GRID MUST COVER THE SPAN.
    span_ns = max(tau_ns);
    req_M = ceil(span_ns/sd);
    req_df = 1/(req_M*sd*1e-9);
    req_B = req_M*req_df;
    summary{end+1} = {g.name, sd/dtau_ns, sd, dtau_ns, dnu_hz, g.M, g.N, ...
        g.df_hz, g.M*g.df_hz, g.N/g.df_hz, C.c_ds_ns, C.c_ds_uma_nlos_ns, ...
        sd > dtau_ns/2, ncell, req_M, req_df, req_B, span_ns}; %#ok<AGROW>
end
FE_summary = summary;
end

% =====================================================================
function [rel,w] = local_ray(A,n,c_ds)
% THE RELATIVE RAY DELAYS AND THE RAY WEIGHTS (7.6-2) AND (7.6-6) FOR A
% GIVEN INTRA-CLUSTER DELAY SPREAD.  THE RELATIVE DRAWS ARE THE ONES OF THE
% GEOMETRY SEED, SCALED BY THE RATIO OF THE DELAY SPREADS.
rel = A.tau_rel_ns(n,:)*(c_ds/A.c_ds_ns);
nr = numel(rel);
w = zeros(1,nr);
for m = 1:nr
    w(m) = exp(-(rel(m)/c_ds)^2) ...
        * exp(-A.alpha_aoa(n,m)^2) * exp(-A.alpha_zoa(n,m)^2);
end
w = w/sum(w);
end
% =====================================================================
function [amin,amax,zmin,zmax,numin,numax] = local_angles(A,n,fd,phi_v)
% THE CONTINUOUS ANGLE AND DOPPLER RANGE OF THE CLUSTER, TAKEN ON THE
% SUPPORT OF ITS ANGULAR DENSITY (THE SECTORS OF THE RAYS AND THE ZENITH
% RANGE OF THE CLUSTER).
e = A.phi_edges(n,:);
nphi = 2001;
ph = linspace(min(e),max(e),nphi);
th = linspace(A.theta_lo(n),A.theta_hi(n),401);
nu = zeros(numel(th),nphi);
for i = 1:numel(th)
    nu(i,:) = fd*sind(th(i)).*cosd(ph-phi_v);
end
amin = min(ph);  amax = max(ph);
zmin = min(th);  zmax = max(th);
numin = min(nu(:));  numax = max(nu(:));
end
% =====================================================================
function [blo,bhi] = local_window99(x,w)
w = w(:);  x = x(:);
[xs,o] = sort(x);  w = w(o);
cw = [0; cumsum(w)];
need = 0.99*cw(end);
best = Inf;  blo = xs(1);  bhi = xs(end);
for a = 1:numel(xs)
    j = find(cw >= cw(a)+need, 1, 'first');
    if isempty(j), break; end
    b = j-1;
    if b < a, break; end
    if (xs(b)-xs(a)) < best
        best = xs(b)-xs(a);  blo = xs(a);  bhi = xs(b);
    end
end
end
