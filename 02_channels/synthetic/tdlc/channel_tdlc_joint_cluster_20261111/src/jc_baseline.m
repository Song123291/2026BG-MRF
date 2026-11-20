function B = jc_baseline(pl_tap, fd, dnu, N, M, seed)
% JC_BASELINE  THE ORIGINAL TDL-C CONSTRUCTION (THE COMMON JAKES OUTER
% PRODUCT) AS THE COMPARISON BASELINE.
%
% IDENTITY: channel_tdlc_joint_cluster_20261111
%
% THE BASELINE OF THE PROJECT IS channel_research_integer_20261026/
% integer_tdl_channel.m: THE EXPECTED POWER IS THE OUTER PRODUCT
%     expected_power = wk * pl.'
% WITH THE JAKES DOPPLER SPECTRUM wk COMMON TO EVERY TAP.
%
% THE BASELINE REFUSES fd >= (N/2-0.5)*dnu (ITS OWN ASSERT, LINE 37): IT
% REQUIRES THE SPECTRUM TO FIT STRICTLY INSIDE THE NYQUIST CELL, AND THE fd
% OF THIS ROUND (7412.535449 Hz) IS LARGER THAN 7382.8125 Hz.  THE BASELINE
% IS THEREFORE EVALUATED ON THE SAME PERIODIC NYQUIST BANDS AS THIS ROUND
% (k = -N/2 .. +N/2, THE TWO HALF BANDS OF THE NYQUIST CELL MERGED INTO THE
% ONE NATIVE ROW), SO THAT ITS EXPECTED POWER CLOSES TO 1.  USING THE
% UNTREATED BASELINE AS THE COMPARISON WOULD COMPARE AGAINST A POWER THAT
% DOES NOT CLOSE (IT LOSES 2.85 % AT THIS fd), WHICH THE TASK FORBIDS.
%
% THE REALISATION USES THE SAME SEED AND THE SAME CONSTRUCTION, SO THE TWO
% COMPLEX CHANNELS SHARE THE SAME STANDARD NORMAL ARRAYS AND THE DIFFERENCE
% IS PURELY THE EXPECTED POWER MAP.

k_all = (-N/2:N/2).';                     % the N+1 half open bands
lo = (k_all-0.5)*dnu;
hi = (k_all+0.5)*dnu;
u_lo = max(-1,min(1,lo/fd));
u_hi = max(-1,min(1,hi/fd));
wk = (asin(u_hi)-asin(u_lo))/pi;          % the Jakes spectrum per band
assert(all(wk>=0),'JC:BASE:WK','the Jakes weights are not non-negative');
assert(abs(sum(wk)-1)<1e-12,'JC:BASE:SUM', ...
    'the Jakes weights on the periodic bands do not close to one');

pl = pl_tap(:);
Pnative = zeros(N,M);
for j = 1:numel(k_all)
    row = mod(k_all(j),N)+1;              % the NATIVE row
    Pnative(row,:) = Pnative(row,:) + wk(j)*pl.';
end
expected_power = fftshift(Pnative,1);      % the SIGNED layout (row r <-> k = r-33)

stream = RandStream('mt19937ar','Seed',seed);
Hsigned = sqrt(expected_power/2).*(randn(stream,N,M)+1i*randn(stream,N,M));
Hnative = ifftshift(Hsigned,1);

B = struct();
B.k_all = k_all;
B.wk = wk;
B.expected_power = expected_power;         % the SIGNED layout (row r <-> k = r-33)
B.H_signed = Hsigned;
B.H_native = Hnative;
B.sum_expected = sum(expected_power(:));
B.fd_hz = fd;
B.dnu_hz = dnu;
B.N = N;  B.M = M;
B.seed = seed;
B.source = 'channel_research_integer_20261026/integer_tdl_channel.m';
B.note = ['the common Jakes outer product, evaluated on the same periodic ' ...
    'Nyquist bands as this round, so that its expected power closes to 1'];
end
