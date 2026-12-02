% One frozen arm function, MECHANICALLY extracted 2026-09-09 by tmp_v538_extract.m from
% v538 sources (see v538_lib_manifest.csv for per-file SHA-256). Body byte-identical to
% source function block; header comment lines below are the only addition.
function y = lse2_local(a, b)
m = max(a, b); y = m+log1p(exp(-abs(a-b)));
end

