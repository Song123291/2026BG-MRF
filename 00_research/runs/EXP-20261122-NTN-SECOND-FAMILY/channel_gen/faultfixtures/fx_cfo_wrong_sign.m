function y = fx_cfo_wrong_sign(x, f_hz, sign, cfg)
%FX_CFO_WRONG_SIGN  FAULT FIXTURE: the common frequency offset is applied
%   with the opposite sign, so the receiver's ideal compensation leaves a
%   residual of twice the offset instead of zero.
%   Deliberately broken copy of src/ns_apply_cfo.m.
%   NOT part of the frozen identity.

Ts = cfg.waveform.ts_s;
n = (0:numel(x)-1).';
y = x .* exp(-sign*1j*2*pi*f_hz*n*Ts);     % FAULT: the sign is flipped
end
