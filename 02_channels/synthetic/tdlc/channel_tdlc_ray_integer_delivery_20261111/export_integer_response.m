% Same frozen rays as the supplied image; integer Doppler counterpart only.
root = fileparts(mfilename('fullpath'));
source = '<WORKTREE>/channel_tdlc_ray_fractional_quick_20261111/data/tdlc_ray_fractional_dd_response.mat';
S = load(source,'OUT'); O = S.OUT; C = O.config;
nu = O.ray.nu_integerised;
k = round(nu/C.dnu_hz);
assert(max(abs(nu(:)/C.dnu_hz-k(:))) < 1e-12);
Y = complex(zeros(C.N,C.M));
for ic = 1:size(k,1)
    col = mod(C.pilot_col0 + O.ray.l_n(ic),C.M)+1;
    for ir = 1:size(k,2)
        row = mod(C.pilot_row0 + k(ic,ir),C.N)+1;
        Y(row,col) = Y(row,col) + C.pilot_symbol*O.ray.g_ray(ic,ir)* ...
            exp(1i*2*pi*nu(ic,ir)*C.pilot_tx_index0/C.fs_hz);
    end
end
waveform_max_error = max(abs(Y(:)-O.Y_integer(:)));
assert(waveform_max_error < 1e-12,'Integer analytic/waveform mismatch');
P = abs(Y).^2; P_ref = max(P(:));
assert(nnz(P)==168,'Unexpected integer support');
tau_rel_us = O.tau_rel_us; doppler_bins = (0:C.N-1)-C.pilot_row0;
nu_hz = doppler_bins*C.dnu_hz;
floor_dB = -50;
Z = floor_dB*ones(size(P));
Z(P>0) = max(floor_dB,10*log10(P(P>0)/P_ref));
fig=figure('Visible','off','Color','w','Position',[100 100 1300 720]);
ax=axes(fig,'FontName','Microsoft YaHei','FontSize',12);
imagesc(ax,tau_rel_us,doppler_bins,Z);
set(ax,'YDir','normal'); colormap(ax,parula(256)); caxis(ax,[floor_dB 0]);
hold(ax,'on'); plot(ax,0,0,'w+','MarkerSize',12,'LineWidth',1.5); hold(ax,'off');
xlabel(ax,'相对导频的时延 \tau_{rel} (\mus)');
ylabel(ax,'整数多普勒格 k');
title(ax,'整数时延、整数多普勒：完整 64×128 导频等效 DD 响应');
set(ax,'XTick',-15:5:15,'YTick',-32:8:24); ax.XAxis.Exponent=0;
cb=colorbar(ax); cb.Label.String='10 log_{10}(|Y|^2 / P_{ref}) (dB)';
exportgraphics(fig,fullfile(root,'integer_full_dd_response.png'),'Resolution',300);
exportgraphics(fig,fullfile(root,'integer_full_dd_response.pdf'),'ContentType','vector');
savefig(fig,fullfile(root,'integer_full_dd_response.fig')); close(fig);
Y_waveform = O.Y_integer;
save(fullfile(root,'integer_dd_response.mat'),'Y','P','P_ref','Y_waveform', ...
    'waveform_max_error','tau_rel_us','doppler_bins','nu_hz','nu','k','C','source');
params=struct('role','integer-Doppler counterpart of the supplied image; not a replacement for other frozen experiments', ...
    'source',source,'N',C.N,'M',C.M,'fc_hz',C.fc_hz,'v_UE_kmh',C.v_UE_kmh, ...
    'df_hz',C.df_hz,'fs_hz',C.fs_hz,'dtau_s',C.dtau_s,'dnu_hz',C.dnu_hz, ...
    'ds_ns',C.ds_ns,'cp_samples',C.cp_samples,'ray_count',numel(k), ...
    'integer_doppler_min',min(k(:)),'integer_doppler_max',max(k(:)), ...
    'occupied_cells',nnz(P),'P_ref',P_ref,'total_response_energy',sum(P(:)), ...
    'display_floor_dB',floor_dB,'waveform_max_error',waveform_max_error, ...
    'display_rule','Exact zeros and nonzero power below -50 dB share the floor color; no interpolation');
fid=fopen(fullfile(root,'parameters.json'),'w');
fprintf(fid,'%s\n',jsonencode(params,'PrettyPrint',true)); fclose(fid);
fprintf('PASS: integer Doppler %d..%d; occupied=%d; waveform error=%.3e; energy=%.12f\n', ...
    min(k(:)),max(k(:)),nnz(P),waveform_max_error,sum(P(:)));
