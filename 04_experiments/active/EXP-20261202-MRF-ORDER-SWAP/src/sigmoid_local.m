% One frozen arm function, MECHANICALLY extracted 2026-09-09 by tmp_v538_extract.m from
% v538 sources (see v538_lib_manifest.csv for per-file SHA-256). Body byte-identical to
% source function block; header comment lines below are the only addition.
function y = sigmoid_local(x)
y = 0.5*(1+tanh(0.5*x)); y = min(max(y, 1e-12), 1-1e-12);
end

