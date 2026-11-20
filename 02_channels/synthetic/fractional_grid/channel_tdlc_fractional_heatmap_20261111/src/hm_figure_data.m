function FD=hm_figure_data(C,R,D,loc,S)
% HM_FIGURE_DATA -- the arrays the three figures are drawn from.
%
% They are stored inside the MAT file so that the exported figures can be
% re-derived from the delivered data alone, without re-running the
% physical link.
FD=struct();
FD.x_full_us=((1:C.M)-(C.pilot_col0+1))*C.delta_tau_s*1e6;
FD.y_full_hz=((1:C.N)-(C.pilot_row0+1))*C.delta_nu_hz;
FD.Zdb_full=D.Zdb;                      % the TRUE dB matrix, -Inf at an exact zero
FD.Zdb_local=D.Zdb(loc.row_idx, loc.col_idx);
FD.P_ref=D.P_ref;
FD.floor_dB=C.floor_dB;
FD.local_rows=loc.rows; FD.local_cols=loc.cols;
FD.local_row_idx=loc.row_idx; FD.local_col_idx=loc.col_idx;
FD.win_rows=mod(C.pilot_row0+(C.win_k_min:C.win_k_max),C.N)+1;
FD.win_cols=(C.pilot_col0+C.ch_expected_bulk_delay)+(C.win_l_min:C.win_l_max)+1;
FD.bulk_delay_us=C.ch_expected_bulk_delay*C.delta_tau_s*1e6;
FD.path_delay_us=(R.meta.effective_delays_samples)*C.delta_tau_s*1e6;
FD.path_doppler_hz=D.nus;
FD.row_energy_dB=10*log10(D.row_energy/max(D.row_energy));
FD.col_energy_dB=10*log10(D.col_energy/max(D.col_energy));
sp=struct('case',{},'fd_hz',{},'Zdb',{},'row_profile_dB',{},'col_profile_dB',{}, ...
    'peak_row',{},'peak_col',{},'peak_value',{});
for i=1:numel(S.cases)
    c=S.cases(i);
    Z=10*log10(c.P/max(c.P(:)));
    Z(c.P==0)=-Inf;
    sp(end+1)=struct('case',c.name,'fd_hz',c.fd_hz,'Zdb',Z, ...
        'row_profile_dB',profile_db(c.row_energy),'col_profile_dB',profile_db(c.col_energy), ...
        'peak_row',c.peak_row,'peak_col',c.peak_col,'peak_value',c.peak_value); %#ok<AGROW>
end
FD.singlepath=sp;
FD.map_window_rows=[25 45];
FD.map_window_cols=[60 88];
end

function v=profile_db(e)
e=e(:); m=max(e);
v=10*log10(max(e,realmin)/m);
v(v<-120)=-120;
end
