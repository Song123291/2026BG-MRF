function verify_official_hbpc(base)
% Independent check: raw 70-channel means -> aggregate table -> exported FIG.
V=readtable(fullfile(base,'results','sr_local_candidates.csv'),'TextType','string');
R=readtable(fullfile(base,'results','sr_local_compare_per_snr.csv'),'TextType','string');
P=readtable(fullfile(base,'figure_data','fig_hbpc_local.csv'),'TextType','string');
f=openfig(fullfile(base,'figures','hbpc_local.fig'),'new','invisible');
cleanup=onCleanup(@()close(f));
ls=findall(f,'Type','line'); count=0; oldWouldFail=0;
for a=["HB" "PC"]
    for c=["native" "cand1"]
        name=a+"_"+c;
        line=ls(arrayfun(@(h)strcmp(h.DisplayName,name),ls));
        assert(numel(line)==1);
        snrs=unique(V.SNR_eq_dB);
        for i=1:numel(snrs)
            use=V.the_arm==a & V.the_candidate==c & V.SNR_eq_dB==snrs(i);
            assert(nnz(use)==70 && numel(unique(V.ci(use)))==70);
            v=V.the_nmse(use); mu=mean(v); db=10*log10(mu);
            r=R(R.the_arm==a & R.the_SNR_eq_dB==snrs(i),:);
            if c=="native", ref=r.the_native_mean_dB; else, ref=r.the_candidate_mean_dB; end
            assert(abs(db-ref)<1e-11);
            p=P(P.the_variant==name & P.SNR_eq_dB==snrs(i),:);
            assert(height(p)==1 && abs(p.the_nmse_dB-db)<1e-11);
            j=find(line.XData==snrs(i));
            assert(numel(j)==1 && abs(line.YData(j)-db)<1e-11);
            if abs(10*log10(v(1))-db)>1e-6, oldWouldFail=oldWouldFail+1; end
            count=count+1;
        end
    end
end
assert(count==28 && oldWouldFail>0);
out=fileparts(mfilename('fullpath'));
fid=fopen(fullfile(out,'official_hbpc_verification.txt'),'w','n','UTF-8');
fprintf(fid,'28/28 official FIG points match independently computed 70-channel linear means.\n');
fprintf(fid,'Raw results, aggregate table, figure CSV, and FIG arrays agree within 1e-11 dB.\n');
fprintf(fid,'Negative control: old first-channel plotting would fail %d/28 points.\n',oldWouldFail);
fclose(fid);
fprintf('OFFICIAL_HBPC_PASS: %d points; first-channel negative control rejected.\n',count);
end
