function export_report_figures()
% Direct MATLAB export from the original editable FIG objects. No screenshots.
dst=fileparts(mfilename('fullpath'));
reportRoot=fileparts(dst);
channelRoot=fullfile(reportRoot,'TDLC完整信道_MATLAB_20261102');
nmseRoot=fullfile(reportRoot,'TDLC_NMSE曲线_MATLAB_20261103');
channelNames={'TDLC_完整信道热力图','TDLC_完整信道三维图'};
inputs={}; categories={}; names={};
for j=1:numel(channelNames)
    inputs{end+1}=fullfile(channelRoot,[channelNames{j} '.fig']); %#ok<AGROW>
    categories{end+1}='信道图'; names{end+1}=channelNames{j}; %#ok<AGROW>
end
for snrMax=[30 50]
    for P=[420 588 756]
        name=sprintf('TDLC_NMSE_SNR_0_%ddB_P%d',snrMax,P);
        inputs{end+1}=fullfile(nmseRoot,[name '.fig']); %#ok<AGROW>
        categories{end+1}=sprintf('NMSE_0_%ddB',snrMax); names{end+1}=name; %#ok<AGROW>
    end
    for mid=1:3
        name=sprintf('TDLC_NMSE_SNR_0_%ddB_matrix%d_allP',snrMax,mid);
        inputs{end+1}=fullfile(nmseRoot,[name '.fig']); %#ok<AGROW>
        categories{end+1}=sprintf('NMSE_0_%ddB',snrMax); names{end+1}=name; %#ok<AGROW>
    end
end
assert(numel(inputs)==14 && all(cellfun(@isfile,inputs)));
combinedPDF=fullfile(dst,'全部图件.pdf');
records=struct([]);
for j=1:numel(inputs)
    outdir=fullfile(dst,categories{j});
    if ~isfolder(outdir), mkdir(outdir); end
    f=openfig(inputs{j},'new','invisible');
    set(f,'Color','white','MenuBar','none','ToolBar','none', ...
        'InvertHardcopy','off','PaperPositionMode','auto');
    % MATLAB's PDF export can replace a tiled-layout Chinese title with '#'.
    % A figure text annotation retains the identical title and embeds its font.
    layouts=findall(f,'-isa','matlab.graphics.layout.TiledChartLayout');
    for q=1:numel(layouts)
        heading=layouts(q).Title.String;
        layouts(q).Title.Visible='off';
        annotation(f,'textbox',[0.04 0.935 0.92 0.052], ...
            'String',heading,'Interpreter','none','FontName','Microsoft YaHei', ...
            'FontSize',15,'FontWeight','normal','EdgeColor','none', ...
            'HorizontalAlignment','center','VerticalAlignment','middle', ...
            'Margin',0,'FitBoxToText','off');
    end
    drawnow;
    [originalData,dataObjects]=data_snapshot(f);
    base=fullfile(outdir,names{j});
    % MATLAB graphics API exports content only, with no desktop or UI frame.
    exportgraphics(f,[base '.png'],'Resolution',600,'BackgroundColor','white');
    if j==2
        % Native high-resolution export avoids seams between coplanar surface
        % facets produced by MATLAB's vector renderer. Never a screen capture.
        contentType='image';
    else
        contentType='vector';
    end
    exportgraphics(f,[base '.pdf'],'ContentType',contentType, ...
        'Resolution',600,'BackgroundColor','white');
    exportgraphics(f,[base '.eps'],'ContentType',contentType, ...
        'Resolution',600,'BackgroundColor','white');
    exportgraphics(f,combinedPDF,'ContentType',contentType, ...
        'Resolution',600,'BackgroundColor','white','Append',j>1);
    assert(isequaln(originalData,data_snapshot(f,dataObjects)), ...
        'Graphic data changed during export');
    copyfile(inputs{j},[base '.fig']);
    png=imfinfo([base '.png']);
    records(j).page=j;
    records(j).category=categories{j};
    records(j).name=names{j};
    records(j).source_fig=inputs{j};
    records(j).png_width=png.Width;
    records(j).png_height=png.Height;
    records(j).export_resolution_dpi=600;
    records(j).data_unchanged=true;
    records(j).pdf_content_type=contentType;
    records(j).png=[base '.png'];
    records(j).pdf=[base '.pdf'];
    records(j).eps=[base '.eps'];
    records(j).matlab=version;
    close(f);
    fprintf('EXPORTED %d/14: %s (%d x %d pixels)\n',j,names{j},png.Width,png.Height);
end
fid=fopen(fullfile(dst,'export_manifest.json'),'w','n','UTF-8');
fprintf(fid,'%s',jsonencode(records,PrettyPrint=true)); fclose(fid);
writetable(struct2table(records),fullfile(dst,'export_manifest.csv'),'Encoding','UTF-8');
fprintf('DONE: 14 original FIGs, 14 PNGs at 600 dpi, 14 PDFs, 14 EPSs, 1 combined PDF.\n');
end

function [S,objs]=data_snapshot(f,objs)
% Capture every actual graphics data array before and after exporting.
if nargin<2, objs=findall(f,'-property','XData'); end
S=cell(numel(objs),1);
props={'Type','Tag','XData','YData','ZData','CData','AlphaData'};
for a=1:numel(objs)
    d=struct();
    for b=1:numel(props)
        if isprop(objs(a),props{b}), d.(props{b})=get(objs(a),props{b}); end
    end
    S{a}=d;
end
end
