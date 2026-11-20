function result = show_integer_channel(ds_ns)
% Show the candidate in interactive MATLAB; preserve other figures/workspace.
% show_integer_channel       : TDL-C, DS=1000 ns, 221 occupied DD cells.
% show_integer_channel(300)  : TDL-C, DS=300 ns, 102 occupied DD cells.
if nargin<1, ds_ns=1000; end
out=fileparts(mfilename('fullpath'));
seed=621000001;
[Hh,meta]=integer_tdl_channel('TDL-C',ds_ns,1875,seed,true);
P=fftshift(abs(Hh).^2,1);
last_l=max(7,max(meta.active_l)); k=-10:10; l=0:last_l;
W=P(k+33,l+1);
assert(nnz(W)==nnz(P) && abs(sum(W(:))-1)<1e-12);
f=figure('Visible','on','Color','w','Name','Integer Doppler TDL-C channel', ...
    'NumberTitle','off','Position',[60 80 1500 690]);
tiledlayout(f,1,2,'TileSpacing','compact','Padding','compact');
nexttile; imagesc(0:127,-32:31,10*log10(max(P,1e-6))); axis xy;
clim([-60 0]); colorbar; hold on;
rectangle('Position',[-.5 -10.5 last_l+1 21], ...
    'EdgeColor',[1 .35 .1],'LineWidth',2);
xlabel('Delay bin l'); ylabel('Signed Doppler bin k'); title('Full channel: 64 x 128');
nexttile; imagesc(l,k,10*log10(max(W,1e-6))); axis xy;
clim([-60 0]); colorbar; xticks(l);
xlabel('Delay bin l'); ylabel('Signed Doppler bin k');
title(sprintf('Observation window: 21 x %d = %d cells',last_l+1,numel(W)));
colormap(f,parula);
sgtitle(f,sprintf('TDL-C PDP | DS=%g ns | integer-Jakes approximation | fd=1875 Hz | %d nonzero cells', ...
    ds_ns,nnz(P)));
drawnow;
result=struct('Hh',Hh,'meta',meta,'P',P,'W',W,'k',k,'l',l,'figure',f);
assignin('base','tdlC_integer',result);
fprintf('MATLAB_CHANNEL_DISPLAY_OK: DS=%g ns; nonzeros=%d; window=21x%d; workspace=tdlC_integer\n', ...
    ds_ns,nnz(P),last_l+1);
fid=fopen(fullfile(out,'interactive_display_status.txt'),'w');
if fid>=0
    fprintf(fid,'MATLAB_CHANNEL_DISPLAY_OK\nDS_ns=%g\nnonzeros=%d\nwindow=21x%d\nfigure_visible=%s\nworkspace=tdlC_integer\n', ...
        ds_ns,nnz(P),last_l+1,get(f,'Visible'));
    fclose(fid);
end
end
