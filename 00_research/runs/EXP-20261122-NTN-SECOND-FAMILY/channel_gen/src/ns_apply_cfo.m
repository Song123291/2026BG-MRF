% identity_group: EST

function y = ns_apply_cfo(x, f_hz, sign, cfg)
%NS_APPLY_CFO  Apply (or compensate) a common frequency offset.
%   y = ns_apply_cfo(x, f_hz, sign, cfg)
%
%   x     : sequence whose ABSOLUTE sample index starts at 0
%   f_hz  : frequency offset in Hz
%   sign  : +1 applies the offset, -1 compensates it
%   cfg   : config struct (cfg.waveform.ts_s)
%
%   The same absolute sample index is used for the transmitter-side
%   application and the receiver-side compensation, so a frame never
%   re-references the public phase.

Ts = cfg.waveform.ts_s;
n = (0:numel(x)-1).';
y = x .* exp(sign*1j*2*pi*f_hz*n*Ts);
end
