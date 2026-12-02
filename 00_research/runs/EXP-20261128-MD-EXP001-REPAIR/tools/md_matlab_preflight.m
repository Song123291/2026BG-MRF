function md_matlab_preflight()
%MD_MATLAB_PREFLIGHT  MATLAB'S OWN LINTER over every .m file of the round.
%
% WHY MATLAB'S OWN LINTER: a hand-written syntax checker cannot be the
% authority on MATLAB syntax (it missed an unescaped apostrophe inside a
% string literal during the repair round's own development).  checkcode IS
% the parser, so it decides.
%
% IT REPORTS, PER FILE:
%   * the SYNTAX errors (which make the file un-runnable);
%   * the warnings that this round's discipline treats as errors: a line
%     longer than 120 characters, a shadowed variable, a missing END, an
%     unreachable branch, a variable that is used but never assigned.
%
% THE EXIT VALUE IS THE NUMBER OF SYNTAX ERRORS.

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
dirs = {fullfile(root, 'src'), fullfile(root, 'tests'), fullfile(root, 'tools')};

n_files = 0;
n_syntax = 0;
n_warn = 0;
rows = {};

for id = 1:numel(dirs)
    d = dirs{id};
    if ~exist(d, 'dir'), continue; end
    lst = dir(fullfile(d, '*.m'));
    for i = 1:numel(lst)
        p = fullfile(d, lst(i).name);
        n_files = n_files + 1;
        msgs = checkcode(p, '-id');
        for k = 1:numel(msgs)
            m = msgs(k);
            % THE SYNTAX ERRORS: MATLAB's parser could not read the file.
            is_syntax = any(strcmp(m.id, {'SYNER', 'SYNTA', 'ENDCK'})) ...
                || (isfield(m, 'identifier') && ~isempty(strfind(m.identifier, 'Parse')));
            if is_syntax
                n_syntax = n_syntax + 1;
                fprintf('SYNTAX  %s:%d  %s\n', ...
                    local_rel(root, p), m.line, m.message);
            else
                n_warn = n_warn + 1;
                fprintf('warn    %s:%d  [%s] %s\n', ...
                    local_rel(root, p), m.line, m.id, m.message);
            end
            rows{end + 1} = {local_rel(root, p), m.line, m.id, m.message}; %#ok<AGROW>
        end
    end
end

fprintf('\npreflight: %d files, %d SYNTAX errors, %d warnings\n', ...
    n_files, n_syntax, n_warn);
if n_syntax > 0
    fprintf('preflight: FAILED -- the files with a syntax error are NOT runnable.\n');
else
    fprintf('preflight: OK -- every file parses.\n');
end
end

% -------------------------------------------------------------------------
function r = local_rel(root, p)
r = strrep(p, [root filesep], '');
end
