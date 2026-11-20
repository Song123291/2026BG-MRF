function make_figures_only()
% MAKE_FIGURES_ONLY  REBUILD THE FIGURES AND THE VERIFICATION FROM THE SAVED
% CASES, WITHOUT RECOMPUTING THE CASES.
out = fileparts(mfilename('fullpath'));
S = load(fullfile(out,'data','all_cases.mat'));
expansion_figures(out,fullfile(out,'figures'),S.E,S.C,S.A,S.P);
fprintf('FIGURES_OK\n');
verify_expansion(out);
end
