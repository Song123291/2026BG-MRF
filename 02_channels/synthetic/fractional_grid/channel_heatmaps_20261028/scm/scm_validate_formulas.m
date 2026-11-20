function tab = scm_validate_formulas(ndraw, fc_hz, v_ms)
% SCM_VALIDATE_FORMULAS  Discriminate the readings of (7.5-9) and (7.5-14).
%
% The text layer of TR 38.901 V18.0.0 drops the radical signs and the
% multiplication/division dots of (7.5-9) and (7.5-14), so the readings are
% not readable from the PDF text.  They are decided here by the model's own
% consistency requirement instead: the realised power-weighted angular spread
% must reproduce the drawn ASA / ZSA, and the realised delay spread must
% reproduce the drawn DS.
%
% For every candidate reading the ensemble mean of
%     realised rms azimuth spread / drawn ASA
%     realised rms zenith  spread / drawn ZSA
%     realised rms delay   spread / drawn DS
% is reported.  A ratio of 1.0 means the reading reproduces the scenario.
%
% ZERO estimator calls.

if nargin<1, ndraw=300; end
if nargin<2, fc_hz=3.5e9; end
if nargin<3, v_ms=3; end

refs=fileparts(mfilename('fullpath'));
csv=fullfile('<WORKTREE>','项目迁移','experiments', ...
    'BGMRF_COMPRESSED_CLUSTER_STUDY_20261027','protocol','refs','trl_ray_offset_table.csv');
assert(exist(csv,'file')==2,'SCM:CSV','ray offset table not found: %s',csv);

azv=1:6; zenv=1:4;
rows=[];
for a=azv
    for z=zenv
        ra=[]; rz=[]; rd=[];
        for s=1:ndraw
            cfg=struct('N',64,'M',128,'df',15e3,'fc_hz',fc_hz,'v_ms',v_ms, ...
                'seed',621000001+s,'hbs_m',10,'hut_m',1.5,'dist_m',150, ...
                'az_ut_rad',2.4,'v_az_rad',1.1,'v_el_rad',0, ...
                'ray_offset_csv',csv,'az_variant',a,'zen_variant',z);
            res=build_scm_dd_channel(cfg);
            ra(end+1)=res.meta.realised_aoa_spread_deg/res.lsp.ASA;
            rz(end+1)=res.meta.realised_zoa_spread_deg/res.lsp.ZSA;
            rd(end+1)=res.meta.realised_ds_ns/(res.lsp.DS*1e9);
        end
        rows=[rows; a z mean(ra) std(ra) mean(rz) std(rz) mean(rd) std(rd)]; %#ok<AGROW>
        fprintf('az%d zen%d : ASA %.4f+-%.4f | ZSA %.4f+-%.4f | DS %.4f+-%.4f\n', ...
            a,z,mean(ra),std(ra),mean(rz),std(rz),mean(rd),std(rd));
    end
end
tab=array2table(rows,'VariableNames', ...
    {'AzVariant','ZenVariant','ASA_ratio','ASA_sd','ZSA_ratio','ZSA_sd','DS_ratio','DS_sd'});
disp(tab);
end
