function R = nt6_probe_report(C)
%NT6_PROBE_REPORT -- WHY DOES THE REPORT's TABLE LOOP FAIL, AND WHY DOES
%THE MATLAB SHA DISAGREE WITH THE FROZEN ONE?
R = struct();
[shdr, srows] = nt6_read_csv(fullfile(C.res_dir,'summary_by_snr.csv'));
R.size_srows = size(srows);
R.class_srows = class(srows);
R.class_row1 = class(srows(1,1));
R.class_field8 = class(srows(1,8));
R.value_field8 = char(srows(1,8));
% THE HASH: THE MATLAB IMPLEMENTATION AGAINST THE FROZEN CSV
[hh, rr] = nt6_read_csv(fullfile(C.root,'source_sha256.csv'));
pc = find(strcmp(hh,'path'),1); sc = find(strcmp(hh,'sha256'),1);
for i = 1:size(rr,1)
    if contains(rr{i,pc},'nt6_arms.m')
        p = fullfile(C.project,rr{i,pc});
        R.frozen_sha = rr{i,sc};
        R.matlab_sha = nt6_local_sha(p);
        R.matlab_sha_one_shot = nt6_sha_num(fileread(p));
        break;
    end
end
end
