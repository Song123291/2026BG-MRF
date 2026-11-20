function B = aad_baseline_jakes(pl, fd, dnu, N, M, seed)
% AAD_BASELINE_JAKES  THE COMMON JAKES CONSTRUCTION (wk*pl.') OF THE BASELINE,
% REPRODUCED ARITHMETICALLY, FOR THE COMPARISON ONLY.
%
% IDENTITY: channel_tdlc_angle_aware_dd_20261111
%
% THE BASELINE IS channel_research_integer_20261026/integer_tdl_channel.m.
% IT GIVES EVERY TAP THE SAME DOPPLER SPECTRUM (the Jakes U shape) and
% FORMS THE 2-D EXPECTED POWER AS THE OUTER PRODUCT
%     expected_power = wk * pl.'
% THE FORMULAS BELOW ARE COPIED FROM THAT FILE LINE BY LINE, INCLUDING THE
% CLIPPING OF THE INTEGRATION LIMITS AT +/-1, SO THE COMPARISON IS OF THE
% CONSTRUCTION AND NOT OF A REIMPLEMENTATION.
%
% THE BASELINE REFUSES fd >= (N/2-0.5)*dnu (its own assert, line 37), i.e.
% IT REQUIRES THE SPECTRUM TO FIT STRICTLY INSIDE THE NYQUIST CELL.  THE fd
% OF THIS ROUND (7412.535449 Hz) IS LARGER THAN (N/2-0.5)*dnu
% (7382.8125 Hz), SO THE BASELINE CANNOT RUN AT THIS fd.  IT IS EVALUATED
% ANYWAY, WITH ITS OWN ARITHMETIC, AND THE POWER IT LOSES IS RECORDED:
% THE BAND [31.5*dnu, 32.5*dnu) HAS NO ROW IN THE 64 SIGNED BINS, SO ITS
% SHARE OF THE JAKES SPECTRUM IS SILENTLY DROPPED.

k = (-N/2:N/2-1).';                     % the signed Doppler bins
lo = max(-1,min(1,(k-.5)*dnu/fd));
hi = max(-1,min(1,(k+.5)*dnu/fd));
wk = (asin(hi)-asin(lo))/pi;
assert(all(wk>=0),'AAD:BASE:WK','the Jakes weights are not non-negative');

pl = pl(:);                              % the baseline holds the PDP as a column
expected_power = wk*pl.';              % the OUTER PRODUCT OF THE BASELINE

% THE POWER THE 64 SIGNED BINS CANNOT HOLD: the band [31.5*dnu, fd].
edge = (N/2-0.5)*dnu;
lost = (asin(1) - asin(min(1,edge/fd)))/pi;
assert(abs(sum(wk)-(1-lost))<1e-12,'AAD:BASE:LOSS', ...
    'the Jakes weights do not close to the lost share');

% THE REALISATION: THE SAME CONSTRUCTION AND THE SAME SEED AS THIS ROUND,
% SO THE TWO COMPLEX CHANNELS SHARE THE SAME STANDARD NORMAL ARRAYS AND
% THE DIFFERENCE IS PURELY THE EXPECTED POWER MAP.
stream = RandStream('mt19937ar','Seed',seed);
Hsigned = sqrt(expected_power/2).*(randn(stream,N,M)+1i*randn(stream,N,M));
Hraw = ifftshift(Hsigned,1);

B = struct();
B.k = k;
B.wk = wk;
B.expected_power = expected_power;
B.H_signed = Hsigned;
B.H_native = Hraw;
B.sum_wk = sum(wk);
B.lost_power_fraction = lost;
B.lost_power_absolute = lost*sum(pl);
B.fd_hz = fd;
B.dnu_hz = dnu;
B.N = N;  B.M = M;
B.seed = seed;
B.nyquist_edge_hz = edge;
B.baseline_precondition_ok = (fd < edge);
B.source = 'channel_research_integer_20261026/integer_tdl_channel.m';
end
