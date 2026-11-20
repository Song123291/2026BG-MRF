function Ydd = eva_pq_otfs_rx(rx, C)
% Matched rectangular pulse OFDM per-symbol CP removal + Zak transform.
assert(numel(rx) == (C.M+C.cp)*C.N, 'EVA:RX_LEN');
r = reshape(rx, C.M+C.cp, C.N);
rdt = r(C.cp+1:end, :).';
Ydd = fft(rdt, [], 1) / sqrt(C.N);
end
