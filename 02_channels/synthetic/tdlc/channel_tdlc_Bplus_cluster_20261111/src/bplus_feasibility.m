function T = bplus_feasibility(C, verbose)
% BPLUS_FEASIBILITY  THE RESOLVABILITY CHECK THAT MUST PRECEDE THE FIGURES.
%
% IDENTITY: channel_tdlc_Bplus_cluster_20261111
%
% FOR EVERY (MODEL, c_DS, GRID) COMBINATION IT RECORDS
%   * the intra-cluster delay spread (the power-weighted standard
%     deviation inside a cluster) and the main power interval;
%   * the intra-cluster Doppler spread and its main power interval;
%   * the scale of both relative to the delay cell dtau and the Doppler
%     cell dnu;
%   * HOW MANY DELAY COLUMNS AND DOPPLER ROWS EVERY CLUSTER ACTUALLY
%     OCCUPIES after the integer mapping;
%   * the FULL cost of the grid: M, N, df, the bandwidth, the frame time,
%     dtau, dnu, the maximum representable delay and the alias-free
%     Doppler range.
%
% THE FLAG 'resolvable' IS TRUE ONLY IF THE INTRA-CLUSTER DELAY SPREAD
% IS LARGER THAN THE DELAY CELL AND THE INTRA-CLUSTER DOPPLER SPREAD IS
% LARGER THAN THE DOPPLER CELL.  A PARAMETER IS NEVER ENLARGED TO MAKE
% THE FLAG TRUE.

if nargin<2 || isempty(verbose), verbose = true; end
rows = cell(0,1);
for mi = 1:numel(C.models)
    model = C.models{mi};
    for ci = 1:numel(C.cDS_candidates)
        cnm = C.cDS_candidates(ci).name;
        for gi = 1:numel(C.M_candidates)
            M = C.M_candidates(gi);
            g = C.grids(gi);
            nr = 20;   % the standard ray count for the feasibility scan
            o = bplus_build_channel(C, model, cnm, M, nr, 'TR_7.7-1', false);
            % the intra-cluster statistics
            sd_d = sqrt(sum(o.P_cluster.*o.var_actual));
            sd_nu = sqrt(sum(o.P_cluster.*o.var_nu));
            p05w = sum(o.P_cluster.*o.intra_delay_p05_ns);
            p95w = sum(o.P_cluster.*o.intra_delay_p95_ns);
            % the occupied cells PER CLUSTER (measured on the integer map)
            cols_per = zeros(24,1);  rows_per = zeros(24,1);
            for n = 1:24
                cols_per(n) = numel(unique(o.l_ray(n,:)));
                rows_per(n) = numel(unique(o.k_ray(n,:)));
            end
            delay_scale = sd_d/(g.dtau_s*1e9);
            dop_scale  = sd_nu/g.dnu_hz;
            resolvable = (delay_scale >= 1) && (dop_scale >= 1);
            rows{end+1} = {model, cnm, C.cDS_candidates(ci).ns, M, C.N, C.df_hz, ...
                g.dtau_s*1e9, g.dnu_hz, g.bw_hz, g.frame_s, g.max_delay_s, ...
                g.alias_free_doppler_hz, sd_d, p95w-p05w, sd_nu, delay_scale, dop_scale, ...
                mean(cols_per), max(cols_per), mean(rows_per), max(rows_per), ...
                resolvable, C.cDS_candidates(ci).status}; %#ok<AGROW>
            if verbose
                fprintf('  feas %s cDS=%-16s M=%5d : intra-delay %.2f ns (%.3f cells), intra-Doppler %.1f Hz (%.3f cells), %s\n', ...
                    model, cnm, M, sd_d, delay_scale, sd_nu, dop_scale, ...
                    bplus_flag(resolvable));
            end
        end
    end
end
T = rows;
end

function s = bplus_flag(r)
if r, s = 'RESOLVABLE'; else, s = 'NOT RESOLVABLE'; end
end
