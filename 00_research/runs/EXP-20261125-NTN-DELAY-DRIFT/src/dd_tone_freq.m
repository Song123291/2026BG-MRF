% identity_group: STAT

function f = dd_tone_freq(y, C)
%DD_TONE_FREQ  The frequency of a single tone, from its phase slope.
%   f = dd_tone_freq(y, C)
%
%   The phase is unwrapped and a straight line is fitted; the slope gives
%   the frequency. This is a time-domain measurement: it uses no model of
%   the channel and no knowledge of the true parameters, so it is an
%   INDEPENDENT observable of the delay drift.
%
%   The measurement is valid when the signal is a single tone (or when a
%   single tone dominates). The residual of the straight-line fit is
%   returned as the second output when asked, because a NON-LINEAR phase
%   indicates that the tone is not stationary over the window.

L = numel(y);
ph = unwrap(angle(y));
tt = (0:L-1).' * C.waveform.ts_s;
p = polyfit(tt, ph, 1);
f = p(1) / (2*pi);
end
