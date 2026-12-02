function R = cfo_report(C)
%CFO_REPORT -- WRITE THE ROUND's REPORT FROM THE DELIVERED TABLES.
%
% IDENTITY: EXP-20261122-NTN-CFORESID
%
% THE REPORT IS PRODUCED BY THE **PYTHON** GENERATOR
% (tools/cfo_report.py): IT READS THE **SAME DELIVERED CSVs** AND IT FAILS
% LOUDLY IF A TABLE OR A COLUMN IS MISSING. EVERY NUMBER IN THE REPORT
% IS THEREFORE READ FROM THE DELIVERED TABLE, NEVER TYPED BY HAND.
R = struct();
script = fullfile(C.root,'tools','cfo_report.py');
assert(exist(script,'file')==2,'CFO:REPORT','the report generator cfo_report.py is missing');
py = '';
pyp = {'<WORKTREE>/.btsgm_venv/Scripts/python.exe', ...
       '<USER>/.venv-html-to-docx/Scripts/python.exe'};
for i = 1:numel(pyp)
    if exist(pyp{i},'file')==2
        py = pyp{i};
        break;
    end
end
assert(~isempty(py),'CFO:REPORT','no python interpreter was found');
report_path = fullfile(C.root,'report','RESULTS_ZH.md');
cmd = sprintf('"%s" -I "%s" "%s" "%s" "%s"', py, script, C.res_dir, report_path, C.identity);
fprintf('  REPORT: %s\n', cmd);
[st,out] = system(cmd);
fprintf('%s',out);
assert(st==0,'CFO:REPORT','the report generator failed (status %d)',st);
assert(exist(report_path,'file')==2,'CFO:REPORT','the report was not written');
R.report_path = report_path;
end
