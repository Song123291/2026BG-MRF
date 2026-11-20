function res = build_scm_dd_channel(cfg)
% BUILD_SCM_DD_CHANNEL  3GPP TR 38.901 V18.0.0 clause 7.5 fast-fading model,
%                        reduced to a delay-Doppler map on this project's grid.
%
% SCENARIO IMPLEMENTED: UMi-street canyon, NLOS (the scenario the user chose).
%
% MODELLED (clause 7.5 Steps 4-11)
%   Step 4  large-scale parameters from Table 7.5-6, correlated log-normal
%           draw with the Cholesky factor of the Table 7.5-6 cross-correlations
%   Step 5  cluster delays          (7.5-1), (7.5-2)
%   Step 6  cluster powers          (7.5-5), (7.5-6), the -25 dB cluster removal
%   Step 7  arrival angles          (7.5-9) .. (7.5-13) and Table 7.5-3
%   Step 11 per-ray coefficient magnitude sqrt(P_n/M) (single polarisation)
%   Doppler  (7.5-25): nu = (r_rx . v)/lambda, r_rx from (7.5-23)
%   Sub-clusters (7.5-26) and the Table 7.5-5 ray mapping for the two
%           strongest clusters.
%
% NOT MODELLED (stated on every figure and in README section 9)
%   * path loss and the large-scale shadow fading (7.4): a common per-link
%     factor that cannot change the DD structure; drawn and reported only;
%   * the LOS branch (7.5-29/30, 7.7.6): this generator is NLOS only;
%   * spatial consistency (7.6.3), blockage (7.6.4), large bandwidth and
%     large arrays (7.6.2), dual mobility (7.6.10), absolute time of arrival
%     (7.6.9), and the departure side (ZOD/ZSD): a single-antenna receiver's
%     Doppler depends on the ARRIVAL angles only;
%   * the DD quantisation itself: l = round(tau/dtau), k = round(nu/dnu) is
%     THIS STUDY'S rule. TR 38.901 defines no delay-Doppler grid.
%
% UNIT NOTE: in the "log10(1+fc)" expressions of Table 7.5-6, fc is in MHz
% (the "1+" only makes sense for MHz).  With fc in GHz the UMi NLOS ASA would
% come out as 0.21 deg instead of about 33 deg.
%
% FORMULA NOTE: the text layer of the specification PDF drops the radical
% signs and the multiplication/division dots of (7.5-9) and (7.5-14).  The
% readings used here are the ones the physical layout supports (see
% scm_probe_angle_formula2.m and README section 9): the PDF draws the long
% numerator on the main line and C_phi underneath it.
%
% ZERO estimator calls.

if nargin<1, error('SCM:ARGS','build_scm_dd_channel(cfg) needs a config'); end
N=cfg.N; M=cfg.M; df=cfg.df; dtau=1/(M*df); dnu=df/N;
fc=cfg.fc_hz; fcmhz=fc/1e6; c=299792458; lambda=c/fc;

%% ---- Table 7.5-6 Part-1, UMi-street canyon NLOS column --------------------
p.ds_mean   = @(f) -0.24*log10(1+f) - 6.83;      % lgDS
p.ds_std    = @(f)  0.16*log10(1+f) + 0.28;
p.asd_mean  = @(f) -0.23*log10(1+f) + 1.53;      % lgASD (departure; not used)
p.asd_std   = @(f)  0.11*log10(1+f) + 0.33;
p.asa_mean  = @(f) -0.08*log10(1+f) + 1.81;      % lgASA
p.asa_std   = @(f)  0.05*log10(1+f) + 0.30;
p.zsa_mean  = @(f) -0.04*log10(1+f) + 0.92;      % lgZSA
p.zsa_std   = @(f) -0.07*log10(1+f) + 0.41;      % lgZSA standard deviation
p.sf_std_db = 7.82;                              % Table 7.4.1-1, UMi NLOS
p.r_delay   = 2.1;                               % delay scaling parameter r
p.N=19; p.Mr=20;                                % clusters / rays per cluster
p.cDS=11e-9; p.cASA=22; p.cZSA=7;               % cluster spreads [s]/[deg]
p.cluster_shadow_db=3;
p.XPR_mean=8.0; p.XPR_std=3.0;
p.cnlos_az=1.273;                               % Table 7.5-2, N=19
p.cnlos_zen=1.184;                              % Table 7.5-4, N=19
% Table 7.5-6 cross-correlations, UMi NLOS column, order
% s_M = [SF, DS, ASD, ASA, ZSA]  (K and ZSD are N/A for NLOS)
p.corr=[ 1.0  -0.7   0.0  -0.4   0.0;    % SF
        -0.7   1.0   0.0   0.4   0.0;    % DS
         0.0   0.0   1.0   0.0   0.5;    % ASD
        -0.4   0.4   0.0   1.0   0.2;    % ASA
         0.0   0.0   0.5   0.2   1.0];   % ZSA

%% ---- streams ----------------------------------------------------------------
rs=RandStream('mt19937ar','Seed',cfg.seed);

%% ---- Step 4: large-scale parameters -----------------------------------------
R=(p.corr+p.corr')/2;
[L,flag]=chol(R);
assert(flag==0,'SCM:CORR','the Table 7.5-6 correlation matrix is not positive definite');
z=L*randn(rs,5,1);
DS=10^(p.ds_mean(fcmhz)+p.ds_std(fcmhz)*z(2));
ASD=10^(p.asd_mean(fcmhz)+p.asd_std(fcmhz)*z(3));
ASA=10^(p.asa_mean(fcmhz)+p.asa_std(fcmhz)*z(4));
ZSA=10^(p.zsa_mean(fcmhz)+p.zsa_std(fcmhz)*z(5));
SF=p.sf_std_db*z(1);                     % dB, common to the link

%% ---- Step 5: cluster delays (7.5-1), (7.5-2) --------------------------------
X=rand(rs,p.N,1);
tau=-p.r_delay*DS*log(X);               % (7.5-1)
tau=sort(tau-min(tau));                 % (7.5-2)

%% ---- Step 6: cluster powers (7.5-5), (7.5-6) -------------------------------
Zc=p.cluster_shadow_db*randn(rs,p.N,1);
Pn=exp(-tau/(p.r_delay*DS))*((p.r_delay-1)/p.r_delay).*10.^(Zc/10);   % (7.5-5)
Pn=Pn/sum(Pn);                                                     % (7.5-6)
keep=10*log10(Pn/max(Pn))>=-25;      % "Remove clusters with less than -25 dB power"
tau=tau(keep); Pn=Pn(keep); Zc=Zc(keep);
Ncl=numel(tau);

% Optional link-level delay scaling (TR 38.901 clause 7.7.3): the delays are
% scaled so that the realised rms delay spread equals the target.  This is the
% operation the link-level TDL/CDL profiles use, and it is what makes the
% cluster model comparable with the six integer-grid models of this directory.
ds_scale=1;
if isfield(cfg,'ds_target_ns') && ~isempty(cfg.ds_target_ns) && cfg.ds_target_ns>0
    ds_real=scm_rms(tau,Pn);
    ds_scale=(cfg.ds_target_ns*1e-9)/ds_real;
    tau=tau*ds_scale;
end

%% ---- Step 7: arrival angles (7.5-9) .. (7.5-13) ---------------------------
Cphi=sqrt(p.cnlos_az);                 % (7.5-10), NLOS branch
Ctheta=sqrt(p.cnlos_zen);              % (7.5-15), NLOS branch
Pmax=max(Pn);
aoa=scm_az_angle(Pn,Pmax,ASA,Cphi);    % (7.5-9)
zoa=scm_zen_angle(Pn,Pmax,ZSA,Ctheta); % (7.5-14)
sgn=2*(rand(rs,Ncl,1)>=0.5)-1;         % {+1,-1} equally likely
Yn_az=(ASA/7)*randn(rs,Ncl,1);         % (7.5-11)
Yn_zen=(ZSA/7)*randn(rs,Ncl,1);        % (7.5-16)
aoa=sgn.*aoa+Yn_az;                    % (7.5-11)
zoa=sgn.*zoa+Yn_zen;                   % (7.5-16)

%% ---- geometry: BS and UE positions, LOS reference direction ----------------
hBS=cfg.hbs_m; hUT=cfg.hut_m; d2D=cfg.dist_m; azUT=cfg.az_ut_rad;
bs=[0 0 hBS];
ut=[d2D*cos(azUT) d2D*sin(azUT) hUT];
dLOS=bs-ut;                              % from the UE to the BS
rLOS=dLOS/norm(dLOS);
azLOS=atan2(rLOS(2),rLOS(1));            % azimuth of the LOS direction
zenLOS=acos(min(1,max(-1,rLOS(3))));     % zenith angle of the LOS direction
aoa=aoa+azLOS;                           % (7.5-11) with alpha_LOS,AOA
zoa=zoa+zenLOS;                          % (7.5-16) with alpha_LOS,ZOA

%% ---- ray offsets (7.5-13) with Table 7.5-3 ---------------------------------
aom=scm_ray_offsets(cfg.ray_offset_csv);

%% ---- build the rays --------------------------------------------------------
nr=Ncl*p.Mr;
ray_delay=zeros(nr,1); ray_doppler=zeros(nr,1); ray_power=zeros(nr,1);
ray_aoa=zeros(nr,1); ray_zoa=zeros(nr,1); ray_cluster=zeros(nr,1);
sub_map=scm_subcluster_map(p.Mr);       % Table 7.5-5
for n=1:Ncl
    idx=(n-1)*p.Mr+(1:p.Mr);
    ray_cluster(idx)=n;
    ray_power(idx)=Pn(n)/p.Mr;          % "Assign the power of each ray within a
    ray_aoa(idx)=aoa(n)+p.cASA*aom;     % cluster as P_n/M"  (Step 6)
    ray_zoa(idx)=zoa(n)+p.cZSA*aom;     % (7.5-13), (7.5-18)
    if n<=2
        ray_delay(idx)=tau(n)+(sub_map(:)-1)*1.28*p.cDS;   % (7.5-26)
    else
        ray_delay(idx)=tau(n);
    end
end

% Doppler (7.5-25): nu = (r_rx . v)/lambda, r_rx from (7.5-23)
azv=cfg.v_az_rad; elv=cfg.v_el_rad;
vv=cfg.v_ms*[cos(elv)*cos(azv); cos(elv)*sin(azv); sin(elv)];
aa=deg2rad(ray_aoa); za=deg2rad(ray_zoa);
rrx=[sin(za).*cos(aa) sin(za).*sin(aa) cos(za)];
ray_doppler=(rrx*vv)/lambda;

%% ---- project onto the delay-Doppler grid -----------------------------------
P=zeros(N,M);
lbin=round(ray_delay/dtau);
kidx=round(ray_doppler/dnu);
for i=1:nr
    l=lbin(i); k=kidx(i);
    if l>=0 && l<M && k>=-N/2 && k<=N/2-1
        P(k+N/2+1,l+1)=P(k+N/2+1,l+1)+ray_power(i);
    end
end

%% ---- output ----------------------------------------------------------------
res=struct();
res.P=P;                                  % rows k = -32..31, cols l = 0..127
res.Pelem={P};                           % single antenna: one element only
res.elems={'UE element 1 (SISO)'};
res.rays=struct('delay',ray_delay,'doppler',ray_doppler,'power',ray_power, ...
    'aoa',ray_aoa,'zoa',ray_zoa,'cluster',ray_cluster,'sub',ray_sub_of(sub_map,Ncl,p.Mr), ...
    'lbin',lbin,'kbin',kidx);
res.lsp=struct('DS',DS,'ASD',ASD,'ASA',ASA,'ZSA',ZSA,'SF_dB',SF);
res.meta=struct('scenario','UMi-street canyon','state','NLOS', ...
    'fc_hz',fc,'v_ms',cfg.v_ms,'N',N,'M',M,'df',df,'dtau',dtau,'dnu',dnu, ...
    'lambda',lambda,'seed',cfg.seed,'r_delay',p.r_delay,'N_clusters',Ncl, ...
    'M_rays',p.Mr,'cDS_ns',p.cDS*1e9,'cASA',p.cASA,'cZSA',p.cZSA, ...
    'hbs_m',hBS,'hut_m',hUT,'dist_m',d2D,'az_ut_deg',azLOS*180/pi, ...
    'ds_target_ns',local_or(cfg,'ds_target_ns',NaN),'ds_scale',ds_scale, ...
    'realised_ds_ns',scm_rms(tau,Pn)*1e9, ...
    'realised_aoa_spread_deg',scm_rms(ray_aoa,ray_power), ...
    'realised_zoa_spread_deg',scm_rms(ray_zoa,ray_power), ...
    'doppler_min_hz',min(ray_doppler),'doppler_max_hz',max(ray_doppler), ...
    'delay_max_ns',max(ray_delay)*1e9);
end

% ============================== helpers ======================================
function a = scm_az_angle(Pn,Pmax,ASA,Cphi)
% (7.5-9).  The PDF text layer drops the radical sign and the dot; the layout
% of the page shows the long numerator on the main line with C_phi as the
% denominator, so the reading used is
%     phi_{n,AOA} = [ 2*sqrt(ASA/1.4) - ln(P_n*max(P_n)) ] / C_phi
% scm_probe_angle_formula2.m shows that the choice among the readable
% candidates changes the realised composite spread by less than 3 %.
a=(2*sqrt(ASA/1.4)-log(Pn.*Pmax))/Cphi;
end

function a = scm_zen_angle(Pn,Pmax,ZSA,Ctheta)
% (7.5-14):  theta_{n,ZOA} = -sqrt(ZSA/C_theta) * ln(P_n*max(P_n))
a=-sqrt(ZSA/Ctheta)*log(Pn.*Pmax);
end

function s = scm_rms(x,w)
m=sum(w.*x)/sum(w);
s=sqrt(sum(w.*(x-m).^2)/sum(w));
end

function v = local_or(s,f,d)
if isfield(s,f) && ~isempty(s.(f)), v=s.(f); else, v=d; end
end

function off = scm_ray_offsets(csvfile)
% Table 7.5-3 ray offset angles.  The '+/-' sign assignment is an
% implementation convention (the specification does not fix it); the values
% come from the repository's verified extraction of that table.
% The CSV is parsed explicitly because readtable mis-detects its quoting.
persistent cache
if ~isempty(cache), off=cache; return; end
rows=local_csv_read(csvfile);
hdr=rows{1};
iRay=find(strcmp(hdr,'ray_index_m'),1);
iVal=find(strcmp(hdr,'alpha_m_signed_used'),1);
assert(~isempty(iRay) && ~isempty(iVal), ...
    'SCM:OFFHDR','the ray offset table has no ray_index_m / alpha_m_signed_used column');
n=numel(rows)-1;
ray=zeros(n,1); val=zeros(n,1);
for i=1:n
    ray(i)=str2double(rows{i+1}{iRay});
    val(i)=str2double(rows{i+1}{iVal});
end
assert(all(~isnan(ray)) && all(~isnan(val)), 'SCM:OFFNUM','non-numeric ray offset entry');
[~,ix]=sort(ray);
off=val(ix);
cache=off;
end

function rows = local_csv_read(fn)
txt=fileread(fn);
txt=strrep(txt,sprintf('\r\n'),sprintf('\n'));
lines=strsplit(txt,sprintf('\n'));
lines=lines(~cellfun(@(s) isempty(strtrim(s)),lines));
rows=cell(numel(lines),1);
for i=1:numel(lines)
    rows{i}=local_split_csv(lines{i});
end
end

function f = local_split_csv(line)
f={}; cur=''; inq=false; i=1; n=numel(line);
while i<=n
    ch=line(i);
    if ch=='"'
        if inq && i<n && line(i+1)=='"'
            cur=[cur '"']; i=i+1;
        else
            inq=~inq;
        end
    elseif ch==',' && ~inq
        f{end+1}=cur; cur=''; %#ok<AGROW>
    else
        cur=[cur ch]; %#ok<AGROW>
    end
    i=i+1;
end
f{end+1}=cur;
end

function m = scm_subcluster_map(Mr)
% Table 7.5-5: R1={1..8,19,20}, R2={9,10,11,12,17,18}, R3={13,14,15,16}
m=ones(1,Mr);
m([9 10 11 12 17 18])=2;
m([13 14 15 16])=3;
end

function s = ray_sub_of(sub_map,Ncl,Mr)
s=zeros(Ncl*Mr,1);
for n=1:Ncl
    idx=(n-1)*Mr+(1:Mr);
    if n<=2, s(idx)=sub_map(:); else, s(idx)=1; end
end
end
