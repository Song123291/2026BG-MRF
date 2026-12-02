function nt6_write_checks(C, fname, R)
%NT6_WRITE_CHECKS -- WRITE THE GATE'S CHECK TABLE (QUOTE-AWARE CSV).
%
% THE COLUMNS ARE: the_group, the_check, the_case, the_detail, the_verdict.
fn = fullfile(C.res_dir,fname);
fid = fopen(fn,'w','n','UTF-8');
assert(fid>0,'NT6:WRITE','cannot write %s',fn);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'the_group,the_check,the_case,the_detail,the_verdict\n');
for i = 1:size(R.rows,1)
    fprintf(fid,'%s,%s,%s,%s,%s\n', ...
        local_q(R.rows{i,1}),local_q(R.rows{i,2}),local_q(R.rows{i,3}), ...
        local_q(R.rows{i,4}),local_q(R.rows{i,5}));
end
fprintf('  CHECKS: %s (%d rows)\n',fn,size(R.rows,1));
end
% ------------------------------------------------------------------------
function s = local_q(s)
s = strrep(s,'"','""');
if contains(s,',') || contains(s,'"') || contains(s,sprintf('\n'))
    s = ['"' s '"'];
end
end
