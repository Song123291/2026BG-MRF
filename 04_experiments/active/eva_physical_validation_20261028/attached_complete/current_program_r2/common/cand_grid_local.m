% CAND_GRID_LOCAL - data-pipeline helper extracted verbatim from the V536 archive (same pipeline / same random streams as main line); archive NOT modified
% extractor: tmp_v5363_extract.m (mechanical block copy, no retyping); manifest+hashes: results/tables/v5361_shared_manifest.csv
function [cand_k, cand_l] = cand_grid_local(Q, ltau, kv)
    cand_k = zeros(Q, 1); cand_l = zeros(Q, 1);
    for q = 1:Q
        cand_k(q) = floor((q-1)/(ltau+1)) - kv;
        cand_l(q) = mod(q-1, ltau+1);
    end
end
