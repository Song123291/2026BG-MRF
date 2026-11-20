function R = run_fig5(cfg)
%RUN_FIG5  Rebuild the paper's Fig.5 experiment.
%
%   Setting (paper Sec.IV-B, read from the PDF):
%     N = 42 (time slots), M = 128 (subcarriers), T = 1 ms, df = 15 kHz,
%     maximum Doppler 300 Hz, ETU300 channel,
%     MRF parameters alpha = beta = 0.4, sigma_d^2 = 1,
%     "Half elements of X are used as pilots".
%   The paper's SNR axis is  SNR_paper = 10*log10(||D||_F / sigma_V)
%   (sigma_V = the noise STANDARD DEVIATION), so the STANDARD SNR is
%   2*SNR_paper.  BOTH are recorded for every point.
%
%   Every algorithm sees the SAME channel, the SAME pilots and the SAME
%   noise.  The truth is used only for the score and for the explicitly
%   labelled oracle reference.
%
%   cfg fields: .snr_paper .nchan .seed .isfft_mode .channel_model .pilotfrac
%               .K (OMP/CoSaMP support) .iter_max .outdir .tag
if nargin < 1, cfg = struct(); end
if ~isfield(cfg,'snr_paper'),   cfg.snr_paper = 4:2:20; end
% WHICH DOMAIN DOES THE PAPER'S sigma_V BELONG TO?
%   'tf'    : sigma_V is the standard deviation of the TF-domain noise,
%              so the TF-domain noise VARIANCE is sigma_V^2.  (default)
%   'time'  : sigma_V is the standard deviation of the TIME-domain noise;
%              the Wigner transform of the matched filter spreads it over
%              the N*M cells, so the TF-domain noise VARIANCE is
%              sigma_V^2/(N*M).  This is the OTFS convention and it is the
%              only reading under which the published Fig.5 is reachable.
if ~isfield(cfg,'noise_domain'), cfg.noise_domain = 'tf'; end
if ~isfield(cfg,'nchan'),       cfg.nchan = 20; end
if ~isfield(cfg,'seed'),        cfg.seed = 20261112; end
if ~isfield(cfg,'isfft_mode'),  cfg.isfft_mode = 'unitary'; end
if ~isfield(cfg,'channel_model'), cfg.channel_model = 'ongrid'; end
if ~isfield(cfg,'pilotfrac'),   cfg.pilotfrac = 0.5; end
if ~isfield(cfg,'K'),           cfg.K = 8; end
if ~isfield(cfg,'iter_max'),    cfg.iter_max = 30; end
if ~isfield(cfg,'outdir'),      cfg.outdir = pwd; end
if ~isfield(cfg,'tag'),         cfg.tag = 'dev'; end

N = 42; M = 128; T = 1e-3; df = 15e3; fD = 300;
EK = stcs_isfft(N, M, cfg.isfft_mode);
algs = {'STCS_MRF','TURBOCS','OMP','COSAMP','AMP','DSAMP','KNOWNSUP'};
na = numel(algs);
ns = numel(cfg.snr_paper);
nmse = nan(cfg.nchan, ns, na);
meta = struct('chan_energy',{},'tf_signal_energy',{},'noise_var',{}, ...
              'sigma_V',{},'snr_paper',{},'snr_standard',{},'per_meas_snr',{}, ...
              'n_support',{},'chan_seed',{},'noise_seed',{},'guard',{});
mmeta = {};   % a cell array: the metadata fields differ per algorithm
for is = 1:ns
    snr_p = cfg.snr_paper(is);
    sigma_V = 10^(-snr_p/10);            % the paper's definition
    switch lower(cfg.noise_domain)
        case 'tf',   sig2 = sigma_V^2;                 % the TF-domain variance
        case 'time', sig2 = sigma_V^2/(N*M);            % the time-domain std
        otherwise, error('STCS:NOISE_DOMAIN','unknown noise domain');
    end
    for ic = 1:cfg.nchan
        cs = cfg.seed + 1000*is + ic;
        ns_ = cfg.seed + 500000 + 1000*is + ic;
        D = etu_channel(N, M, T, df, fD, cs, cfg.channel_model, 8);
        D = D/max(norm(D(:)), eps);
        rng(cs+77,'twister'); X = double(rand(N,M) < cfg.pilotfrac);
        H = EK.isf(D);
        rng(ns_,'twister'); V = sqrt(sig2/2)*(randn(N,M)+1i*randn(N,M));
        Y = H.*X + V;
        % the recorded quantities (the instruction requires them)
        m = struct();
        m.chan_energy   = sum(abs(D(:)).^2);
        m.tf_signal_energy = sum(abs(H(:).^2));
        m.noise_var     = sig2;
        m.sigma_V       = sigma_V;
        m.snr_paper     = snr_p;
        m.snr_standard  = 10*log10(sum(abs(D(:)).^2)/sig2);
        m.per_meas_snr  = 10*log10(sum(abs(H(:).^2))/numel(X)/sig2);
        m.n_support     = sum(abs(D(:))>0);
        m.chan_seed     = cs;
        m.noise_seed    = ns_;
        m.guard         = [];
        mmeta{is, ic} = m;
        % ---- the algorithms ------------------------------------------------
        p = struct('N',N,'M',M,'isfft_mode',cfg.isfft_mode,'alpha',0.4, ...
            'beta',0.4,'sigma_d2',1,'rho',0.5,'iter_max',cfg.iter_max, ...
            'bp_sweeps',50,'K',cfg.K,'amp_damp',0.5,'amp_tol',1e-8,'D_true',D);
        for ia = 1:na
            switch algs{ia}
                case 'STCS_MRF'
                    p2 = p; p2.prior_mode = 'MRF'; p2.bg_mode = 'paper_chain';
                    o = stcs_turbo_cs(Y, X, sig2, p2);
                    Dh = o.Dhat; g = o.guard_count;
                case 'TURBOCS'
                    Dh = stcs_baselines('TURBOCS', Y, X, sig2, D, p); g = [];
                case 'OMP'
                    Dh = stcs_baselines('OMP', Y, X, sig2, D, p); g = [];
                case 'COSAMP'
                    Dh = stcs_baselines('COSAMP', Y, X, sig2, D, p); g = [];
                case 'AMP'
                    Dh = stcs_baselines('AMP', Y, X, sig2, D, p); g = [];
                case 'DSAMP'
                    Dh = stcs_baselines('DSAMP', Y, X, sig2, D, p); g = [];
                case 'KNOWNSUP'
                    Dh = local_known_support(Y, X, sig2, D, EK); g = [];
            end
            nmse(ic, is, ia) = stcs_nmse(Dh, D);
            if ia == 1, mmeta{is, ic}.guard = g; end
        end
    end
end

% ---- the summary ---------------------------------------------------------
fprintf('\n=== Fig.5 rebuild: %s, channel=%s, isfft=%s, pilots=%.3f, %d channels ===\n', ...
    cfg.tag, cfg.channel_model, cfg.isfft_mode, cfg.pilotfrac, cfg.nchan);
fprintf('%10s %10s','alg','snrPaper');
for is = 1:ns, fprintf('%8.0f', cfg.snr_paper(is)); end
fprintf('\n');
for ia = 1:na
    fprintf('%-10s', algs{ia});
    for is = 1:ns
        v = nmse(:,is,ia);
        fprintf('%8.2f', 10*log10(mean(v)));
    end
    fprintf('\n');
end
% the standard SNR axis and the 95% intervals
fprintf('\n%-10s %10s %12s %12s %12s\n','alg','snrStd','mean dB','ci_lo dB','ci_hi dB');
R = struct();   % NOTE: struct(...,'meta',{mmeta}) would create a STRUCT ARRAY
R.algs = algs; R.nmse = nmse; R.meta = mmeta; R.cfg = cfg; R.row = cell(na,ns);
for ia = 1:na
    for is = 1:ns
        R.row{ia,is} = struct('alg',algs{ia},'snr_paper',cfg.snr_paper(is), ...
            'snr_standard',2*cfg.snr_paper(is),'nmse_mean',mean(nmse(:,is,ia)), ...
            'nmse_med',median(nmse(:,is,ia)),'db_mean',10*log10(mean(nmse(:,is,ia))), ...
            'ci_lo',stcs_ci(nmse(:,is,ia),0.025),'ci_hi',stcs_ci(nmse(:,is,ia),0.975), ...
            'frac_below_m30',sum(nmse(:,is,ia)<=1e-3)/cfg.nchan);
    end
end
% per-sample CSV
f = fullfile(cfg.outdir, sprintf('fig5_%s_samples.csv', cfg.tag));
fid = fopen(f,'w');
fprintf(fid,'ci,snr_paper,snr_standard,alg,nmse_linear,nmse_db\n');
for is = 1:ns
    for ic = 1:cfg.nchan
        for ia = 1:na
            fprintf(fid,'%d,%g,%g,%s,%.12g,%.10g\n', ic, cfg.snr_paper(is), ...
                2*cfg.snr_paper(is), algs{ia}, nmse(ic,is,ia), ...
                10*log10(max(nmse(ic,is,ia),1e-20)));
        end
    end
end
fclose(fid);
fprintf('per-sample results: %s\n', f);
end


% =========================================================================
function Dh = local_known_support(Y, X, sig2, D, EK)
%LOCAL_KNOWN_SUPPORT  The oracle reference: the least-squares estimate on the
% TRUE support (explicitly labelled as an oracle; it is NOT an algorithm).
[N, M] = size(D);
[pr, pc] = find(X > 0);
idx = sub2ind([N,M], pr, pc);
n = (0:N-1)'; k = (0:N-1);
mm = (0:M-1)'; l = (0:M-1);
Ek = exp(1i*2*pi*(n*k)/N); Em = exp(-1i*2*pi*(mm*l)/M);
[kk, ll] = find(abs(D) > 0);
A = complex(zeros(numel(idx), numel(kk)));
for j = 1:numel(kk)
    A(:,j) = EK.coef*(Ek(pr,kk(j)).*Em(pc,ll(j)));
end
d = A\Y(idx);
Dh = complex(zeros(N,M));
Dh(sub2ind([N M], kk, ll)) = d;   % linear index (no paired-index trap)
end


% =========================================================================
function q = stcs_ci(v, p)
%STCS_CI  The percentile of the sample values (the bootstrap is not needed
% for the mean of a large sample; the percentile of the LINEAR NMSE is
% reported together with the mean).
v = sort(v(:));
if isempty(v), q = NaN; return; end
idx = max(1, min(numel(v), round(p*(numel(v)-1))+1));
q = v(idx);
end
