function run_fresh_channel()
% Run the current native channel generator once with a new recorded seed.
base=fileparts(mfilename('fullpath'));
root=fileparts(base);
migration=fullfile(root,char([39033 30446 36801 31227]));
addpath(fullfile(migration,'experiments','BGMRF_BG_GEM_NATIVE_CRB_20261023','src'));
addpath(fullfile(migration,'experiments','CHANNEL_NATIVE_RADIUS_20261014'));
addpath(fullfile(migration,'current_program_r2','common'));
C=bgc_config();
cc=struct('N',C.N,'M',C.M,'df',C.df,'kv',C.channel_kv, ...
    'ltau',C.channel_ltau,'Q',C.Q_gen,'n_main',C.n_main,'n_sub',C.n_sub, ...
    'eva_delay_ns',C.eva_delay_ns,'eva_power_db',C.eva_power_db);
cc.groups={'BASE','DELAY_NARROW','DOPPLER_NARROW','BOTH_NARROW'};
cc.hw=[C.delay_hw C.doppler_hw;1 2;2 1;1 1];
[cc.ck,cc.cl]=cand_grid_local(cc.Q,cc.ltau,cc.kv);
rng('shuffle'); seed=randi([1 2^31-1]);
out=fullfile(base,sprintf('run_seed_%d',seed));
assert(exist(out,'dir')~=7,'Fresh run directory already exists');
mkdir(out);
diary(fullfile(out,'run.log'));
cleanup=onCleanup(@()diary('off'));
fprintf('Fresh channel generator: %s\n',which('cnr_channel'));
fprintf('New random seed: %d (chosen before generation; one draw only)\n',seed);
[h_gen,~,info]=cnr_channel(cc,seed,C.group_index_base);
assert(isequal(size(info.Hh),[64 128]));
assert(strcmp(info.group,'BASE') && info.n_paths==72);
assert(abs(norm(info.Hh(:))-1)<1e-12);
RAW=struct('Hh',info.Hh,'chan_seed',seed,'group','BASE');
[RAW.ck1,RAW.cl1]=cand_grid_local(C.Q,C.win_ltau,C.win_kv);
RAW.h1=complex(zeros(C.Q,1));
for q=1:C.Q
    RAW.h1(q)=RAW.Hh(mod(RAW.ck1(q),C.N)+1,RAW.cl1(q)+1);
end
raw_path=fullfile(out,'fresh_channel.mat');
generator=which('cnr_channel');
generated_at=datestr(now,31);
save(raw_path,'RAW','info','cc','C','h_gen','generator','generated_at');
render_fresh_channel(raw_path,out);
fprintf('FRESH_RUN_COMPLETE generator_calls=1 estimator_calls=0\n');
fprintf('OUTPUT_DIRECTORY=%s\n',out);
fid=fopen(fullfile(base,'latest_run.txt'),'w','n','UTF-8');
fprintf(fid,'%s',out); fclose(fid);
end
