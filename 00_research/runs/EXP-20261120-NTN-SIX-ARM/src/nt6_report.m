function R = nt6_report(C)
%NT6_REPORT -- WRITE THE ROUND's REPORT FROM THE DELIVERED TABLES.
%
% IDENTITY: EXP-20261120-NTN-SIX-ARM (AND ITS DERIVED ROUNDS)
%
% THE REPORT IS PRODUCED BY THE **PYTHON** GENERATOR
% (tools/nt6_report.py): IT READS THE **SAME DELIVERED CSVs** AND IT FAILS
% LOUDLY IF A TABLE OR A COLUMN IS MISSING. THE MATLAB-SIDE TABLE SHAPES
% (THE CSV READER RETURNS A NESTED TABLE: rows(i,j) IS A 1-BY-1 CELL)
% MAKE A MATLAB WRITER FRAGILE, WHILE THE GENERATOR ITSELF IS THE ONE
% THAT PRODUCES THE DELIVERED REPORT.
%
% THE GENERATOR IS CALLED WITH **THIS ROUND's OWN** RESULTS DIRECTORY,
% REPORT PATH AND IDENTITY, SO A DERIVED ROUND (e.g. THE EXTENDED-SNR
% CURVE) WRITES INTO ITS OWN DIRECTORIES AND NEVER INTO THE PARENT's.
R = struct();
script = '';
cands = {fullfile(C.root,'tools','nt6_report.py'), ...
         fullfile(C.src_dir,'..','tools','nt6_report.py')};
for i = 1:numel(cands)
    if exist(cands{i},'file')==2
        script = cands{i};
        break;
    end
end
assert(~isempty(script),'NT6:REPORT','the report generator nt6_report.py was not found');
py = '';
pyp = {'<WORKTREE>/.btsgm_venv/Scripts/python.exe', ...
       '<USER>/.venv-html-to-docx/Scripts/python.exe'};
for i = 1:numel(pyp)
    if exist(pyp{i},'file')==2
        py = pyp{i};
        break;
    end
end
assert(~isempty(py),'NT6:REPORT','no python interpreter was found');
report_path = fullfile(C.root,'report','RESULTS_ZH.md');
cmd = sprintf('"%s" -I "%s" "%s" "%s" "%s"', py, script, C.res_dir, report_path, C.identity);
fprintf('  REPORT: %s\n', cmd);
[st,out] = system(cmd);
fprintf('%s',out);
assert(st==0,'NT6:REPORT','the report generator failed (status %d)',st);
assert(exist(report_path,'file')==2,'NT6:REPORT','the report was not written');
R.report_path = report_path;
end
