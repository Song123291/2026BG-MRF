function rows = nt6_read_all(C)
%NT6_READ_ALL -- READ EVERY SLOT's ROWS INTO ONE TABLE.
%
% THE CASE FILES ARE READ IN THE DELIVERED ORDER (THE FILE NAMES SORTED),
% SO THE TABLE's ORDER IS THE DELIVERY's OWN.
d = dir(fullfile(C.res_dir,'case','*.csv'));
names = {d.name};
[~,ord] = sort(names);
names = names(ord);
hdr = {}; data = {};
for i = 1:numel(names)
    fn = fullfile(C.res_dir,'case',names{i});
    [h,r] = nt6_read_csv(fn);
    if isempty(hdr)
        hdr = h;
    else
        assert(isequal(hdr,h),'NT6:STATS','the case files have different headers');
    end
    data = [data; r]; %#ok<AGROW>
end
rows = struct();
rows.header = hdr;
rows.data = data;
rows.idx = @(name) local_find(hdr,name);
end
% ------------------------------------------------------------------------
function i = local_find(hdr,name)
i = find(strcmp(hdr,name),1);
assert(~isempty(i),'NT6:STATS','the column %s is missing',name);
end
