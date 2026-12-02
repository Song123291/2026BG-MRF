function f = ns_residual_offset(rxv, ref, fs)
%NS_RESIDUAL_OFFSET  Residual frequency offset from the phase slope.
%   f = ns_residual_offset(rxv, ref, fs)
%
%   rxv : the received waveform after a compensation
%   ref : the reference waveform (the same reception without the offset)
%   fs  : the sample rate
%
%   The phase difference between the two waveforms is unwrapped and a
%   straight line is fitted to it; its slope divided by 2*pi gives the
%   residual frequency offset. The method resolves offsets far below one
%   delay-Doppler cell, which is what the residual-offset sensitivity
%   points require.

if nargin < 3 || isempty(fs)
    error('NS:RESOFF:ARGS', 'The sample rate is required.');
end
n = min(numel(rxv), numel(ref));
d = angle(rxv(1:n) .* conj(ref(1:n)));
d = unwrap(d);
idx = (0:n-1).';
A = [ones(n,1) idx];
p = A\d;
f = p(2)*fs/(2*pi);
end
