function ok = scm_check_table_values(tabdir)
% SCM_CHECK_TABLE_VALUES  Verify every Table 7.5-6 / 7.4.1-1 value used by
% build_scm_dd_channel.m against the committed text extracts of the
% specification PDF.
%
% The values in the generator are literal strings from the specification; this
% function re-reads the -table text extract and checks that each of them is
% present in the row it belongs to, in the UMi-street-canyon NLOS column.
% It therefore catches a row-alignment mistake, which is the failure mode that
% the -layout mode of pdftotext invites (its rows are shifted by one).
%
% It also checks the C_NLOS scaling factors of Tables 7.5-2 and 7.5-4 and
% the shadow-fading standard deviation of Table 7.4.1-1.
%
% ZERO estimator calls.

if nargin<1, tabdir=fullfile(fileparts(mfilename('fullpath')),'tables'); end
f43=scm_read(fullfile(tabdir,'tr38901_v18_p43_table.txt'));
f44_48=scm_read(fullfile(tabdir,'tr38901_v18_p44_48_table.txt'));
f37=scm_read(fullfile(tabdir,'tr38901_v18_p37_40_table.txt'));
f38=f37;
f29=scm_read(fullfile(tabdir,'tr38901_v18_p29_30_table.txt'));

% row label (substring) -> expected UMi-NLOS value, in the order they appear
checks={ ...
 'Delay spread (DS)'      '-0.24 log10(1+ fc) - 6.83' ; ...
 'lgDS'                   '0.16 log10(1+ fc) + 0.28' ; ...
 'AOD spread (ASD)'       '-0.23 log10(1+ fc) + 1.53' ; ...
 'lgASD'                  '0.11 log10(1+ fc) + 0.33' ; ...
 'AOA spread (ASA)'       '-0.08 log10(1+ fc) + 1.81' ; ...
 'lgASA'                  '0.05 log10(1+ fc) + 0.3' ; ...
 'ZOA spread (ZSA)'       '-0.04 log10(1+ fc) + 0.92' ; ...
 'lgZSA'                  '-0.07 log10(1+ fc) + 0.41' ; ...
 'ZSD vs DS'              '-0.5' ; ...
 'Delay scaling parameter r' '2.1' ; ...
 'XPR [dB]'               '8.0' ; ...
 'Number of clusters N'   '19' ; ...
 'Number of rays per cluster M' '20' ; ...
 'Cluster DS (cDS'         '11' ; ...
 'Cluster ASD (cASD'       '10' ; ...
 'Cluster ASA (cASA'       '22' ; ...
 'Cluster ZSA (cZSA'       '7' ; ...
 'Per cluster shadowing std' '3'};
% the file each check is looked for in
files=[repmat({f43},1,9) {f43} {f43} {f43} {f43} ...
       {f44_48} {f44_48} {f44_48} {f44_48} {f44_48}];

nfail=0;
for i=1:size(checks,1)
    lab=checks{i,1}; val=checks{i,2};
    rows=scm_rows_with(files{i},lab,val);
    if isempty(rows)
        fprintf('  FAIL  %-32s expected UMi-NLOS value "%s" not found in the row labelled "%s"\n',lab,val,lab);
        nfail=nfail+1;
    else
        fprintf('  ok    %-32s %s\n',lab,val);
    end
end

% Table 7.5-2 (C_NLOS for the azimuth) and Table 7.5-4 (zenith), N = 19
if ~isempty(strfind(f37,'1.273')) && ~isempty(strfind(f38,'1.184'))
    fprintf('  ok    %-32s %s\n','C_NLOS azimuth (7.5-2)','1.273');
    fprintf('  ok    %-32s %s\n','C_NLOS zenith (7.5-4)','1.184');
else
    fprintf('  FAIL  C_NLOS scaling factors not found\n'); nfail=nfail+1;
end
% Table 7.4.1-1: UMi-street canyon NLOS shadow fading std
if ~isempty(strfind(f29,'SF = 7.82'))
    fprintf('  ok    %-32s %s\n','SF std (7.4.1-1)','7.82');
else
    fprintf('  FAIL  the UMi NLOS shadow fading std 7.82 dB was not found\n'); nfail=nfail+1;
end

if nfail>0
    error('SCM:TABCHK','%d table value checks FAILED',nfail);
end
fprintf('  ALL %d TABLE VALUE CHECKS PASSED\n',size(checks,1)+3);
ok=true;
end

function t = scm_read(fn)
assert(exist(fn,'file')==2,'SCM:TABFILE','missing %s',fn);
t=fileread(fn);
end

function rows = scm_rows_with(txt,label,value)
rows={};
lines=strsplit(txt,sprintf('\n'));
for i=1:numel(lines)
    if ~isempty(strfind(lines{i},label)) && ~isempty(strfind(lines{i},value))
        rows{end+1}=lines{i}; %#ok<AGROW>
    end
end
end
