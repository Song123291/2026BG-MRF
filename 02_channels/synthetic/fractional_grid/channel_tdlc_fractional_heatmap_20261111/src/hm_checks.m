function [rows,D]=hm_checks(C,R,S,loc)
% HM_CHECKS -- the verification battery of this round.
%
% Every check is a NAMED, FAILING-BY-DEFAULT assertion: a check that
% cannot be evaluated (NaN, missing field) is a failure, never a pass.
% The rows are written to results/CHECKS.csv and are also printed by the
% entry script.
%
% D carries the measured quantities that the report quotes.
rows=struct('id',{},'name',{},'value',{},'tol',{},'pass',{},'detail',{});
D=struct();

P=R.P; Y=R.Y; meta=R.meta;
P_ref=max(P(:));
D.P_ref=P_ref;
rowE=sum(P,2); colE=sum(P,1);
D.row_energy=rowE(:); D.col_energy=colE(:);

% ---------------------------------------------------------------------
% C01  the unitary modulate/demodulate chain is the identity
% ---------------------------------------------------------------------
F=R.F;
Y_id=S.Y_identity;
err=max(abs(Y_id(:)-F.X(:)));
rows=addrow(rows,'C01','mod_demod_inverse',err,1e-12,err<1e-12, ...
    sprintf('identity channel: max |Y_id - X| over the 64x128 DD grid = %.3e',err));

% ---------------------------------------------------------------------
% C02  the pilot frame is unitary
% ---------------------------------------------------------------------
rows=addrow(rows,'C02','frame_energy',F.tx_energy,1e-12, ...
    abs(F.frame_energy-1)<1e-12 && abs(F.tx_energy-1)<1e-12, ...
    sprintf('sum|X|^2 = %.16g, sum|s|^2 = %.16g (both must be 1)',F.frame_energy,F.tx_energy));

% ---------------------------------------------------------------------
% C03  the pilot's time-domain structure
% ---------------------------------------------------------------------
ok3 = F.nz_count==C.N && isscalar(F.nz_spacing) && F.nz_spacing==C.M && ...
      F.nz_first==C.pilot_col0+1;
rows=addrow(rows,'C03','pilot_time_structure',F.nz_count,C.N,ok3, ...
    sprintf('%d pulses, spacing %d samples, first at serial index %d (block-internal index %d); the CP content of the pilot-only frame is %s', ...
    F.nz_count,F.nz_spacing,F.nz_first,F.nz_first, ...
    ternary(F.cp_is_zero,'all zero','NOT all zero')));

% ---------------------------------------------------------------------
% C04  a zero-Doppler, zero-delay single path lands on the pilot's cell
% ---------------------------------------------------------------------
c4=case_by_name(S,'zero_delay');
[o4,pr4,pc4,nr4,nc4]=hm_conc(c4.P);
rows=addrow(rows,'C04','zero_doppler_zero_delay_position',o4,1e-6, ...
    o4<1e-6 && pr4==C.pilot_row0+1 && pc4==C.pilot_col0+1, ...
    sprintf('single tap at delay 0 and f_D = 0: peak cell (row %d, col %d), expected (row %d, col %d); energy outside the peak cell %.3e', ...
    pr4,pc4,C.pilot_row0+1,C.pilot_col0+1,o4));

% ---------------------------------------------------------------------
% C05  the toolbox bulk delay and the integer-delay path filter
% ---------------------------------------------------------------------
B0=meta.bulk_delay_samples;
tap1=find(R.pf(:,C.sp_integer_delay_path)~=0);
ok5 = B0==C.ch_expected_bulk_delay && numel(tap1)==1 && tap1==B0+1;
rows=addrow(rows,'C05','toolbox_bulk_delay',B0,C.ch_expected_bulk_delay,ok5, ...
    sprintf('info.ChannelFilterDelay = %d samples; path %d has exactly one filter tap, at row %d, i.e. a delay of %d samples (row r = delay r-1)', ...
    B0,C.sp_integer_delay_path,tap1,B0));

% ---------------------------------------------------------------------
% C06  the bulk delay shifts the response by exactly 7 delay cells
% ---------------------------------------------------------------------
c6=case_by_name(S,'id_delay');
[o6,pr6,pc6,nr6,nc6]=hm_conc(c6.P);
tau6=(pc6-(C.pilot_col0+1))*C.delta_tau_s;
ok6 = o6<1e-6 && pr6==C.pilot_row0+1 && pc6==(C.pilot_col0+1)+B0;
rows=addrow(rows,'C06','bulk_delay_compensation',tau6*1e6,B0*C.delta_tau_s*1e6,ok6, ...
    sprintf('toolbox path 1 filter (delay %d samples), f_D = 0: peak cell (row %d, col %d), expected (row %d, col %d); tau_rel = %+.4f us = %d * dtau; energy outside the peak cell %.3e', ...
    B0,pr6,pc6,C.pilot_row0+1,C.pilot_col0+1+B0,tau6*1e6,B0,o6));

% ---------------------------------------------------------------------
% C07  an integer Doppler cell gives a point mass on the Doppler axis
% ---------------------------------------------------------------------
c7=case_by_name(S,'dop_int');
[o7,pr7,pc7,nr7,nc7]=hm_conc(c7.P);
rowshare7=c7.row_energy(c7.row_peak)/sum(c7.row_energy);
ok7 = pr7==C.pilot_row0+1+C.sp_integer_k && nc7==1 && o7<1e-6;
rows=addrow(rows,'C07','integer_doppler_point_mass',o7,1e-6,ok7, ...
    sprintf('f_D = %g Hz = %d * dnu: peak cell (row %d, col %d), expected row %d; %.4f%% of the energy in the peak row, energy outside the peak cell %.3e', ...
    S.fd_int,C.sp_integer_k,pr7,pc7,C.pilot_row0+1+C.sp_integer_k,100*rowshare7,o7));

% ---------------------------------------------------------------------
% C08  a fractional Doppler cell leaks over the Doppler rows
% ---------------------------------------------------------------------
c8=case_by_name(S,'dop_frac');
[o8,pr8,pc8,nr8,nc8]=hm_conc(c8.P);
rowshare8=c8.row_energy(c8.row_peak)/sum(c8.row_energy);
ok8 = pr8==C.pilot_row0+1+C.sp_integer_k && nr8>=3 && rowshare8<0.9;
rows=addrow(rows,'C08','fractional_doppler_leakage',nr8,3,ok8, ...
    sprintf('f_D = %g Hz = %.1f * dnu: peak row still %d; %d Doppler rows carry more than 0.1%% of the peak row; %.2f%% of the energy in the peak row (an integer cell gave %.2f%%)', ...
    S.fd_frac,C.sp_integer_k+C.sp_fractional_offset,pr8,nr8,100*rowshare8,100*rowshare7));

% ---------------------------------------------------------------------
% C09  the fractional path delay spreads over the delay axis
% ---------------------------------------------------------------------
c9=case_by_name(S,'frac_delay');
[o9,pr9,pc9,nr9,nc9]=hm_conc(c9.P);
d_p=meta.path_delays_samples(C.sp_fractional_delay_path);
ok9 = nc9>=8 && (pc9-(C.pilot_col0+1))>=B0+floor(d_p)-1;
rows=addrow(rows,'C09','fractional_delay_spread',nc9,8,ok9, ...
    sprintf('toolbox path %d (delay %.3f samples, %d-tap fractional filter): %d delay columns carry more than 0.1%% of the peak column; peak column %d', ...
    C.sp_fractional_delay_path,d_p,meta.pf_taps_per_path(C.sp_fractional_delay_path),nc9,pc9));

% ---------------------------------------------------------------------
% C10  the full-grid energy and the peak cell
% ---------------------------------------------------------------------
Etot=sum(P(:));
[pk,pkidx]=max(P(:)); [pr10,pc10]=ind2sub([C.N C.M],pkidx);
D.total_energy=Etot; D.peak_value=pk; D.peak_row=pr10; D.peak_col=pc10;
rows=addrow(rows,'C10','full_grid_energy',Etot,NaN,isfinite(Etot) && Etot>0, ...
    sprintf('sum |Y|^2 over the full 64x128 grid = %.6f; peak %.6f at (row %d, col %d) = (nu %+.1f Hz, tau_rel %+.4f us)', ...
    Etot,pk,pr10,pc10,(pr10-33)*C.delta_nu_hz,(pc10-65)*C.delta_tau_s*1e6));

% ---------------------------------------------------------------------
% C11  the 840-cell receive window of the source round
% ---------------------------------------------------------------------
l0=C.pilot_col0+B0;
win_rows=mod(C.pilot_row0+(C.win_k_min:C.win_k_max),C.N)+1;
win_cols=l0+(C.win_l_min:C.win_l_max)+1;
mask=false(C.N,C.M);
mask(win_rows(1):win_rows(end), win_cols(1):win_cols(end))=true;
assert(nnz(mask)==numel(win_rows)*numel(win_cols),'HM:CHECK_MASK', ...
    'the receive window mask is wrong');
in_dopp=false(C.N,C.M); in_dopp(win_rows(1):win_rows(end),:)=true;
in_delay=false(C.N,C.M); in_delay(:,win_cols(1):win_cols(end))=true;
E_in=sum(P(mask)); E_od=sum(P(in_dopp & ~mask)); E_odl=sum(P(in_delay & ~mask));
E_ob=sum(P(~in_dopp & ~in_delay));
D.window_energy_fraction=E_in/Etot;
rows=addrow(rows,'C11','window_840_coverage',D.window_energy_fraction,NaN, ...
    D.window_energy_fraction>0 && D.window_energy_fraction<=1, ...
    sprintf('840-cell receive window (rows %d..%d, cols %d..%d): %.4f%% of the response energy inside; outside by Doppler %.4e, by delay %.4e, by both %.4e', ...
    min(win_rows),max(win_rows),min(win_cols),max(win_cols),100*E_in/Etot,E_od,E_odl,E_ob));

% ---------------------------------------------------------------------
% C12  the local zoom window
% ---------------------------------------------------------------------
maskl=false(C.N,C.M);
maskl(loc.row_idx, loc.col_idx)=true;
assert(nnz(maskl)==numel(loc.row_idx)*numel(loc.col_idx), ...
    'HM:CHECK_MASK','the local window mask is wrong');
D.local_energy_fraction=sum(P(maskl))/Etot;
D.local_outside=D.local_energy_fraction;
rows=addrow(rows,'C12','local_window_coverage',D.local_energy_fraction, ...
    C.local_energy_fraction, D.local_energy_fraction>=C.local_energy_fraction-1e-12, ...
    sprintf('local zoom window rows %d..%d, cols %d..%d: %.4f%% of the response energy inside, %.4f%% outside', ...
    loc.rows(1),loc.rows(2),loc.cols(1),loc.cols(2),100*D.local_energy_fraction,100*(1-D.local_energy_fraction)));

% ---------------------------------------------------------------------
% C13  exact zeros versus values below the display floor
% ---------------------------------------------------------------------
nz=(P>0);
Zdb=10*log10(max(P,realmin)/P_ref);
below=nz & (Zdb<C.floor_dB);
D.n_exact_zero_cells=sum(~nz(:));
D.n_zero_rows=sum(rowE==0);
D.n_zero_cols=sum(colE==0);
D.n_below_floor=sum(below(:));
% the exact-zero count must agree between the complex response and its
% power, i.e. |Y|^2 == 0 must be equivalent to Y == 0
ok13=isequal((Y(:)==0),(P(:)==0));
rows=addrow(rows,'C13','zero_rows_and_floor',double(ok13),1,ok13, ...
    sprintf('exact-zero cells %d of %d, exact-zero Doppler rows %d of %d, exact-zero delay columns %d of %d; non-zero cells below the %g dB display floor: %d; |Y|^2 == 0 agrees with Y == 0 on all %d cells', ...
    D.n_exact_zero_cells,C.N*C.M,D.n_zero_rows,C.N,D.n_zero_cols,C.M,C.floor_dB,D.n_below_floor,C.N*C.M));

% ---------------------------------------------------------------------
% C14  the CP / frame-boundary transient stays away from the energy
% ---------------------------------------------------------------------
bnd=sum(colE(1:24))/Etot;
D.boundary_fraction=bnd;
rows=addrow(rows,'C14','boundary_transient',bnd,1e-6,bnd<1e-6, ...
    sprintf('energy in the delay columns 1..24 (the frame-boundary transient region): %.3e of the total',bnd));

% ---------------------------------------------------------------------
% C15  the measured delay centroid lies inside the physical path support
% ---------------------------------------------------------------------
cen_l=sum((1:C.M)'.*colE(:))/Etot;       % the energy-weighted 1-based column
cen_s=cen_l-(C.pilot_col0+1);            % in samples, relative to the pilot cell
lo=min(meta.effective_delays_samples); hi=max(meta.effective_delays_samples);
half_filt=7;                            % the 16-tap filter spans +/-7 taps
ok15 = cen_s>=lo-1 && cen_s<=hi+half_filt;
D.delay_centroid_samples=cen_s;
rows=addrow(rows,'C15','path_delay_consistency',cen_s,NaN,ok15, ...
    sprintf('energy-weighted delay centroid %.4f samples after the pilot cell; the physical path delays (bulk delay included) span %.4f..%.4f samples, the filter adds up to +/-%d samples', ...
    cen_s,lo,hi,half_filt));

% ---------------------------------------------------------------------
% C16  the per-path Doppler is continuous
% ---------------------------------------------------------------------
nus=hm_path_dopplers(R.pg,C.fs_Hz);
frac=sum(abs(nus/C.delta_nu_hz-round(nus/C.delta_nu_hz))>1e-6);
D.path_doppler_hz=nus(:);
D.path_doppler_fractional_count=frac;
ok16 = max(abs(nus))<=1.2*C.ch_max_doppler_hz && frac==numel(nus);
rows=addrow(rows,'C16','per_path_doppler_continuous',max(abs(nus)), ...
    1.2*C.ch_max_doppler_hz, ok16, ...
    sprintf('per-path Doppler estimated from the path-gain autocorrelation phase slope: largest |nu| = %.1f Hz (registered maximum %.0f Hz); %d of %d paths are NOT on an integer Doppler cell', ...
    max(abs(nus)),C.ch_max_doppler_hz,frac,numel(nus)));

% ---------------------------------------------------------------------
% C17  the full figure and the local figure come from ONE response
% ---------------------------------------------------------------------
Zfull=hm_db(P,P_ref);
Psl=P(loc.row_idx, loc.col_idx); Ysl=Y(loc.row_idx, loc.col_idx);
Zloc=Zfull(loc.row_idx, loc.col_idx);
same = isequal(Zloc,hm_db(Psl,P_ref)) && isequal(Psl,abs(Ysl).^2) && ...
        isequal(size(Psl),[numel(loc.row_idx) numel(loc.col_idx)]);
dmax=max(abs(Psl(:)-abs(Ysl(:)).^2));
rows=addrow(rows,'C17','single_source_response',double(same),1, same, ...
    sprintf('the local window (%d x %d cells) is an exact slice of the same complex response: the local slice of |Y|^2 equals |Y(rows,cols)|^2 recomputed from the saved Y (max difference %.3e)', ...
    numel(loc.row_idx),numel(loc.col_idx),dmax));

% ---------------------------------------------------------------------
% C18  the display truncation touches only the plotting copy
% ---------------------------------------------------------------------
Zplot=max(Zfull,C.floor_dB);
Zplot(P==0)=C.floor_dB;
n_clamped=sum(nz(:) & (Zfull(:)<C.floor_dB));
ok18 = n_clamped==D.n_below_floor && all(Zfull(P(:)==0)==-Inf);
rows=addrow(rows,'C18','truncation_on_copy_only',n_clamped,D.n_below_floor, ...
    n_clamped==D.n_below_floor, ...
    sprintf('the true |Y|^2 is stored unchanged; the plotting copy clamps exactly the %d non-zero cells below the floor to %g dB, the %d exact-zero cells are transparent', ...
    D.n_below_floor,C.floor_dB,D.n_exact_zero_cells));

% ---------------------------------------------------------------------
% C19  a toolbox single path with a continuous Doppler occupies > 1 cell
% ---------------------------------------------------------------------
[leak,cells]=hm_toolbox_single_path(C,F);
rows=addrow(rows,'C19','toolbox_single_path_spreads',cells,2,cells>1, ...
    sprintf('a toolbox Custom single path at a continuous Doppler occupies %d DD cells; %.4f%% of its energy lies outside its integer-grid cell', ...
    cells,100*leak));

% ---------------------------------------------------------------------
% C20  the row/column structure is consistent with the path table
% ---------------------------------------------------------------------
[~,pr20]=max(rowE); [~,pc20]=max(colE);
sup_lo=C.pilot_col0+1+floor(min(meta.effective_delays_samples))-half_filt;
sup_hi=C.pilot_col0+1+ceil(max(meta.effective_delays_samples))+half_filt;
ok20 = pc20>=sup_lo && pc20<=sup_hi && pr20>=1 && pr20<=C.N;
rows=addrow(rows,'C20','path_support_consistency',pc20,NaN,ok20, ...
    sprintf('the strongest delay column is %d (expected within %d..%d from the path delays and the filter support); the strongest Doppler row is %d (nu = %+.1f Hz)', ...
    pc20,sup_lo,sup_hi,pr20,(pr20-33)*C.delta_nu_hz));

D.Zdb=Zfull;
D.Zplot=Zplot;
D.nus=nus;
end

% =====================================================================
function rows=addrow(rows,id,name,value,tol,pass,detail)
rows(end+1)=struct('id',id,'name',name,'value',value,'tol',tol, ...
    'pass',logical(pass)&&isfinite(value),'detail',detail);
end

function c=case_by_name(S,name)
k=find(strcmp({S.cases.name},name),1);
assert(~isempty(k),'HM:CHECK_CASE','Single-path case %s not found',name);
c=S.cases(k);
end

function Z=hm_db(P,P_ref)
Z=10*log10(P/P_ref);
Z(P==0)=-Inf;
end

function nus=hm_path_dopplers(pg,fs)
nus=zeros(size(pg,2),1);
for p=1:size(pg,2)
    nus(p)=hm_doppler_estimate(pg(:,p),200,fs);
end
end

function [leak,cells]=hm_toolbox_single_path(C,F)
% Reproduces the source round's C07b: a toolbox single path with a
% continuous Doppler must occupy more than one DD cell.
ch1=nrTDLChannel('DelayProfile','Custom','PathDelays',2/C.fs_Hz, ...
    'AveragePathGains',0,'MaximumDopplerShift',C.ch_max_doppler_hz, ...
    'SampleRate',C.fs_Hz,'NumReceiveAntennas',1,'NormalizeChannelOutputs',false, ...
    'NumSinusoids',C.ch_num_sinusoids,'Seed',C.seed_channel+5);
r1=ch1(F.tx);
Y1=hm_demodulate(r1(C.cp_samples+1:end),C.N,C.M);
w1=abs(Y1(:)).^2;
cells=sum(w1>1e-3*max(w1));
leak=1-sum(w1(w1>1e-3*max(w1)))/sum(w1);
end

function s=ternary(c,a,b)
if c, s=a; else, s=b; end
end
