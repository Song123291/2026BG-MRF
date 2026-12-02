function nt6_write_case(fn, rows)
%NT6_WRITE_CASE -- WRITE ONE SLOT's SIX ROWS (QUOTE-AWARE CSV).
hdr = {'the_case_id','the_snr_dB','the_budget','the_algorithm_id','the_arm', ...
    'the_input_sha256','the_nmse_linear','the_nmse_dB','the_iters_actual', ...
    'the_iters_budget','the_wall_s','the_cost_prep_s','the_cost_solver_s', ...
    'the_n_outer','the_n_inner','the_n_calls','the_status','the_failure_reason', ...
    'the_failure_id','the_h_hat_sha256','the_stop_reason','the_engine_version', ...
    'the_tau','the_obs_seed','the_n_paths','the_n_occupied','the_Q','the_P'};
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'NT6:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',strjoin(hdr,','));
for i = 1:size(rows,1)
    ncol = size(rows,2);
    cells = cell(1,ncol);
    for j = 1:ncol
        cells{j} = local_str(rows{i,j});
    end
    fprintf(fid,'%s\n',strjoin(cells,','));
end
end
% ------------------------------------------------------------------------
function s = local_str(v)
if ischar(v)
    s = v;
elseif isnumeric(v) && isscalar(v)
    if isnan(v), s = 'NaN'; elseif isinf(v), s = sign(v)*Inf; s = num2str(v); else, s = num2str(v,'%.17g'); end
else
    s = '';
end
s = strrep(s,'"','""');
if contains(s,',') || contains(s,'"') || contains(s,sprintf('\n'))
    s = ['"' s '"'];
end
end
