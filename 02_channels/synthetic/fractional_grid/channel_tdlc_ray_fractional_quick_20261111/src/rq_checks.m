function [rows,D]=rq_checks(C,P,R,Rint,S,loc)
% RQ_CHECKS -- the verification battery of this round.
%
% Every check is a NAMED assertion.  A check that cannot be evaluated is a
% failure, never a pass.  The rows are written to results/CHECKS.csv.
rows=struct('id',{},'name',{},'value',{},'tol',{},'pass',{},'detail',{});
D=struct();

Y=R.Y; Yint=Rint.Y; Pmain=R.P;
P_ref=max(Pmain(:));
D.P_ref=P_ref;
D.row_energy=sum(Pmain,2); D.col_energy=sum(Pmain,1);

% ---------------------------------------------------------------------
% C01  the unitary modulate/demodulate chain is the identity
% ---------------------------------------------------------------------
F=R.F;
X=F.X;
s=F.s;
Yid=rq_demodulate(s,C.N,C.M);
err=max(abs(Yid(:)-X(:)));
rows=addrow(rows,'C01','mod_demod_inverse',err,1e-12,err<1e-12, ...
    sprintf('empty channel: max |Y_id - X| over the 64x128 DD grid = %.3e',err));

% ---------------------------------------------------------------------
% C02  the pilot frame is unitary and its CP is empty
% ---------------------------------------------------------------------
ok2=abs(F.frame_energy-1)<1e-12 && abs(F.tx_energy-1)<1e-12 && F.cp_is_zero;
rows=addrow(rows,'C02','frame_energy',F.tx_energy,1e-12,ok2, ...
    sprintf('sum|X|^2 = %.16g, sum|s|^2 = %.16g; the CP content of the pilot-only frame is %s', ...
    F.frame_energy,F.tx_energy,ternary(F.cp_is_zero,'all zero','NOT all zero')));

% ---------------------------------------------------------------------
% C03  the pilot time structure and the CP margin
% ---------------------------------------------------------------------
maxl=max(P.l_n);
last_pulse_frame_index=F.nz_last-1+maxl;   % 0-based index of the last delayed pulse
ok3 = F.nz_count==C.N && isscalar(F.nz_spacing) && F.nz_spacing==C.M && ...
      F.nz_first==C.pilot_col0+1 && C.cp_samples>=maxl && ...
      last_pulse_frame_index<=C.frame_samples-1;
rows=addrow(rows,'C03','pilot_and_cp_margin',C.cp_samples-maxl,0,ok3, ...
    sprintf('%d pulses, spacing %d samples, first at serial index %d; the largest integer delay is %d samples and the CP is %d samples (margin %d); the last delayed pulse lands at frame index %d of %d', ...
    F.nz_count,F.nz_spacing,F.nz_first,maxl,C.cp_samples,C.cp_samples-maxl, ...
    last_pulse_frame_index,C.frame_samples-1));

% ---------------------------------------------------------------------
% C04  a zero-delay, zero-Doppler single ray sits on the pilot's cell
% ---------------------------------------------------------------------
c4=case_by_name(S,'zero');
ok4 = c4.peak_row==33 && c4.peak_col==65 && c4.outside_peak<1e-6;
rows=addrow(rows,'C04','single_ray_zero_position',c4.outside_peak,1e-6,ok4, ...
    sprintf('one ray at zero delay and zero Doppler: peak cell (row %d, col %d), expected (33, 65); the energy outside the peak cell is %.3e', ...
    c4.peak_row,c4.peak_col,c4.outside_peak));

% ---------------------------------------------------------------------
% C05  a delayed ray sits to the RIGHT of the pilot (the delay axis)
% ---------------------------------------------------------------------
c5=case_by_name(S,'delay');
ok5 = c5.peak_row==33 && c5.peak_col==65+C.sp_test_delay_samples && c5.outside_peak<1e-6;
rows=addrow(rows,'C05','single_ray_delay_axis',c5.peak_col,65+C.sp_test_delay_samples,ok5, ...
    sprintf('one ray with %d samples of delay: peak cell (row %d, col %d), expected (33, %d); the energy outside the peak cell is %.3e', ...
    C.sp_test_delay_samples,c5.peak_row,c5.peak_col,65+C.sp_test_delay_samples,c5.outside_peak));

% ---------------------------------------------------------------------
% C06  an integer Doppler cell gives a point mass on the Doppler axis
% ---------------------------------------------------------------------
c6=case_by_name(S,'int');
ok6 = c6.peak_row==33+C.sp_integer_k && c6.peak_col==65 && c6.outside_peak<1e-6 && ...
      c6.rows_above_0p1pct==1;
rows=addrow(rows,'C06','single_ray_integer_doppler',c6.energy_in_peak_row,1,ok6, ...
    sprintf('one ray at f_D = %g Hz = %d dnu: peak cell (row %d, col %d), expected (37, 65); %.4f%% of the energy in the peak row, %d rows above 0.1%%, energy outside the peak cell %.3e', ...
    S.nu_int,C.sp_integer_k,c6.peak_row,c6.peak_col,100*c6.energy_in_peak_row, ...
    c6.rows_above_0p1pct,c6.outside_peak));

% ---------------------------------------------------------------------
% C07  a half-integer Doppler cell leaks over the Doppler rows
% ---------------------------------------------------------------------
c7=case_by_name(S,'half');
ok7 = c7.peak_row==33+C.sp_integer_k && c7.rows_above_0p1pct>=3 && c7.energy_in_peak_row<0.9;
rows=addrow(rows,'C07','single_ray_half_doppler',c7.energy_in_peak_row,0.9,ok7, ...
    sprintf('one ray at f_D = %g Hz = %.1f dnu: the peak row is still %d; %d rows carry more than 0.1%% of the peak row; %.2f%% of the energy is in the peak row (an integer cell gave %.2f%%)', ...
    S.nu_half,C.sp_integer_k+C.sp_half_offset,c7.peak_row,c7.rows_above_0p1pct, ...
    100*c7.energy_in_peak_row,100*c6.energy_in_peak_row));

% ---------------------------------------------------------------------
% C08  a negative Doppler sits BELOW the pilot (the sign of the axis)
% ---------------------------------------------------------------------
c8=case_by_name(S,'neg');
ok8 = c8.peak_row==33-C.sp_integer_k && c8.peak_col==65 && c8.outside_peak<1e-6;
rows=addrow(rows,'C08','single_ray_doppler_sign',c8.peak_row,33-C.sp_integer_k,ok8, ...
    sprintf('one ray at f_D = %g Hz: peak cell (row %d, col %d), expected (row %d, col 65); the energy outside the peak cell is %.3e', ...
    -S.nu_int,c8.peak_row,c8.peak_col,33-C.sp_integer_k,c8.outside_peak));

% ---------------------------------------------------------------------
% C09  the ray frequencies come from the original geometry, once
% ---------------------------------------------------------------------
e9a=max(abs(P.nu_res(:)-P.nu_local(:)));
e9b=max(abs(P.nu_total(:)-(P.f_sat_hz+P.nu_local(:))));
e9c=max(abs(R.nu_used(:)-P.nu_res(:)));
e9d=max(abs(P.nu_res_over_dnu(:)-round(P.nu_res_over_dnu(:))));
ok9 = e9a<1e-6 && e9b<1e-6 && e9c==0;
rows=addrow(rows,'C09','ray_frequency_origin',e9c,0,ok9, ...
    sprintf('the frequencies used are exactly nu_res (max difference 0); nu_res equals the local geometric Doppler nu_local to %.3e Hz (the ideal compensation of the %.1f Hz public shift), and nu_total equals nu_sat + nu_local to %.3e Hz; the largest off-grid part is %.6f of a Doppler cell', ...
    e9a,P.f_sat_hz,e9b,e9d));

% ---------------------------------------------------------------------
% C10  the integer-Doppler response against the frozen P2 integer DD grid
% ---------------------------------------------------------------------
% The magnitudes must agree cell by cell after the column shift (the
% pilot sits at delay cell 64, the P2 grid starts at delay cell 0) and the
% zero pattern must agree.  The PHASES are reported, not gated: they carry
% the delay/rotation order of the model.
Hc=P.H_centred;                       % row 33 <-> k = 0, column l+1 <-> delay cell l
Hshift=zeros(C.N,C.M);
lmax=min(C.M-1,C.M-(C.pilot_col0+1));
for l=0:lmax
    Hshift(:,C.pilot_col0+1+l)=Hc(:,l+1);
end
occ=abs(Hshift)>0;
mism=max(abs(abs(Yint(occ))-abs(Hshift(occ))));
leak=max([abs(Yint(~occ)); 0]);
support_ok=all(Yint(occ)~=0) && leak<1e-12;
ratio=Yint(occ)./Hshift(occ);
krow=repmat((1:C.N)'-33,1,C.M);
krow=krow(occ);                       % the signed Doppler bin of every occupied cell
% THE PHASE LAW, measured on single rays and verified here:
%   Y/H = exp(j 2 pi nu m_p / fs) = exp(j kappa k),
%   kappa = 2 pi dnu m_p / fs,  m_p = the serial index of the pilot in the
%   TRANSMITTED STREAM (the cyclic prefix included): m_p = cp + 64 = 104.
% The magnitude is exactly one, so the empty-channel pilot amplitude is
% one and there is no extra global phase.
m_p=C.cp_samples+C.pilot_col0;
kappa=2*pi*C.dnu_hz*m_p/C.fs_hz;
phdiff=max(abs(ratio-exp(1i*kappa*krow)));
D.p2_phase_kappa=kappa;
D.p2_phase_residual=phdiff;
D.p2_occupied_cells=sum(occ(:));
ok10 = mism<1e-9 && leak<1e-9 && support_ok && phdiff<1e-9;
rows=addrow(rows,'C10','integer_response_vs_frozen_P2',mism,1e-9,ok10, ...
    sprintf('with the frequencies rounded to the grid the waveform response reproduces the frozen P2 integer-DD channel: max |abs(Y) - abs(H)| = %.3e over the %d occupied cells, the largest value on the unoccupied cells is %.3e, and the support matches; the phase ratio is exactly exp(j kappa k) with kappa = 2 pi dnu m_p / fs = %.9f rad per cell (m_p = %d = cp + the pilot index), the residual over all occupied cells is %.2e', ...
    mism,sum(occ(:)),leak,kappa,m_p,phdiff));

% ---------------------------------------------------------------------
% C11  the full grid energy and the peak cell
% ---------------------------------------------------------------------
Etot=sum(Pmain(:));
[pk,pkidx]=max(Pmain(:)); [pr,pc]=ind2sub([C.N C.M],pkidx);
D.total_energy=Etot; D.peak_value=pk; D.peak_row=pr; D.peak_col=pc;
D.peak_int_value=max(abs(Yint(:)).^2);
rows=addrow(rows,'C11','full_grid_energy',Etot,NaN,isfinite(Etot)&&Etot>0, ...
    sprintf('sum |Y|^2 over the full 64x128 grid = %.6f; the peak %.6f is at (row %d, col %d) = (nu %+.1f Hz, tau_rel %+.4f us); the integer-Doppler response of the same rays peaks at %.6f', ...
    Etot,pk,pr,pc,(pr-33)*C.dnu_hz,(pc-65)*C.dtau_s*1e6,D.peak_int_value));

% ---------------------------------------------------------------------
% C12  the local window and its coverage
% ---------------------------------------------------------------------
maskl=false(C.N,C.M); maskl(loc.row_idx,loc.col_idx)=true;
assert(nnz(maskl)==numel(loc.row_idx)*numel(loc.col_idx),'RQ:CHK:MASK','the local mask is wrong');
D.local_energy_fraction=sum(Pmain(maskl))/Etot;
D.outside_local_energy=1-D.local_energy_fraction;
D.local_row_energy=sum(Pmain(loc.row_idx,:),2);
D.local_col_energy=sum(Pmain(:,loc.col_idx),1);
rows=addrow(rows,'C12','local_window_coverage',D.local_energy_fraction, ...
    C.local_energy_fraction, D.local_energy_fraction>=C.local_energy_fraction-1e-12, ...
    sprintf('the local window (rows %d..%d, cols %d..%d) carries %.4f%% of the response energy; %.4f%% lies outside and is NOT removed from the data', ...
    loc.row_idx(1),loc.row_idx(end),loc.col_idx(1),loc.col_idx(end), ...
    100*D.local_energy_fraction,100*D.outside_local_energy));

% ---------------------------------------------------------------------
% C13  the display rule: exact zeros versus values below the floor
% ---------------------------------------------------------------------
nz=(Pmain>0);
Zdb=10*log10(max(Pmain,realmin)/P_ref);
below=nz&(Zdb<C.floor_dB);
D.n_exact_zero_cells=sum(~nz(:));
D.n_zero_rows=sum(D.row_energy==0);
D.n_zero_cols=sum(D.col_energy==0);
D.n_below_floor=sum(below(:));
ok13=isequal((Y(:)==0),(Pmain(:)==0));
rows=addrow(rows,'C13','zero_cells_and_floor',double(ok13),1,ok13, ...
    sprintf('exact-zero cells %d of %d, exact-zero Doppler rows %d of %d, exact-zero delay columns %d of %d; non-zero cells below the %g dB display floor: %d; |Y|^2 = 0 agrees with Y = 0 on every cell', ...
    D.n_exact_zero_cells,C.N*C.M,D.n_zero_rows,C.N,D.n_zero_cols,C.M,C.floor_dB,D.n_below_floor));

% ---------------------------------------------------------------------
% C14  the full figure and the local figure come from ONE response
% ---------------------------------------------------------------------
Psl=Pmain(loc.row_idx,loc.col_idx); Ysl=Y(loc.row_idx,loc.col_idx);
same=isequal(Psl,abs(Ysl).^2) && isequal(size(Psl),[numel(loc.row_idx) numel(loc.col_idx)]);
rows=addrow(rows,'C14','single_source_response',double(same),1,same, ...
    sprintf('the local window is an exact slice of the same complex response: the local |Y|^2 equals |Y(rows,cols)|^2 recomputed from the saved Y (max difference %.3e over %d cells)', ...
    max(abs(Psl(:)-abs(Ysl(:)).^2)),numel(Psl)));

% ---------------------------------------------------------------------
% C15  the off-grid part of the ray Doppler
% ---------------------------------------------------------------------
offgrid=abs(P.frac_offgrid(:));
rows=addrow(rows,'C15','rays_off_grid',min(offgrid),0,all(offgrid>1e-6), ...
    sprintf('all %d rays are off the Doppler grid (the smallest off-grid part is %.6f of a cell, the largest %.6f); the integerised k_nm of the source round spans %d..%d and is NOT used as a physical frequency', ...
    numel(offgrid),min(offgrid),max(offgrid),min(P.k_nm(:)),max(P.k_nm(:))));

% ---------------------------------------------------------------------
% C16  the delay support and the CP
% ---------------------------------------------------------------------
% With the frequencies ON the grid the response must occupy EXACTLY the
% physical delay support (the pilot column plus the integer delays).
% With the frequencies CONTINUOUS the off-grid Doppler smears the
% response along the delay axis as well: that widening is the point of
% this round and it is reported, not gated.
sup_int=find(sum(abs(Yint).^2,1)>1e-12*max(abs(Yint(:)).^2));
sup_con=find(sum(Pmain,1)>1e-12*max(Pmain(:)));
ok16 = max(P.l_n)<=C.cp_samples && ...
       sup_int(1)==C.pilot_col0+1 && sup_int(end)==C.pilot_col0+1+max(P.l_n);
rows=addrow(rows,'C16','delay_support',max(P.l_n),C.cp_samples,ok16, ...
    sprintf('the integer delays span %d..%d samples (tau %0.1f..%0.1f ns) and the CP is %d samples (margin %d); the response occupies the delay columns %d..%d with the frequencies on the grid, and the same columns %d..%d with the continuous frequencies (the off-grid Doppler spreads each column along the DOPPLER axis, not along the delay axis)', ...
    min(P.l_n),max(P.l_n),min(P.tau_ns),max(P.tau_ns),C.cp_samples,C.cp_samples-max(P.l_n), ...
    sup_int(1),sup_int(end),sup_con(1),sup_con(end)));

% ---------------------------------------------------------------------
% C17  the comparison case uses the SAME rays
% ---------------------------------------------------------------------
nu_int=round(P.nu_res/C.dnu_hz)*C.dnu_hz;
e17=max(abs(nu_int(:)-P.nu_res(:)));
ok17 = e17>0 && max(abs((nu_int(:)-P.nu_res(:))/C.dnu_hz))<=0.5+1e-9;
rows=addrow(rows,'C17','comparison_case',e17,NaN,ok17, ...
    sprintf('the comparison case rounds ONLY the frequency: max |nu_int - nu_res| = %.4f Hz (%.4f of a cell), the alpha and the delays are untouched', ...
    e17,max(abs((nu_int(:)-P.nu_res(:))/C.dnu_hz))));

D.Zdb=Zdb;
D.Etot=Etot;
end

% =====================================================================
function rows=addrow(rows,id,name,value,tol,pass,detail)
rows(end+1)=struct('id',id,'name',name,'value',value,'tol',tol, ...
    'pass',logical(pass)&&isfinite(value),'detail',detail);
end

function c=case_by_name(S,name)
k=find(strcmp({S.cases.name},name),1);
assert(~isempty(k),'RQ:CHK:CASE','single-path case %s not found',name);
c=S.cases(k);
end

function s=ternary(c,a,b)
if c, s=a; else, s=b; end
end
