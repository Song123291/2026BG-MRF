function [h_dd, H] = fx_swap_axes(y_rx, cfg)
%FX_SWAP_AXES  FAULT FIXTURE: the two delay-Doppler axes are swapped.
%   Deliberately broken copy of src/ns_dd_response.m.
%   The returned grid is the transpose of the correct one, i.e. the delay
%   axis and the Doppler axis are exchanged.
%   NOT part of the frozen identity: it lives in faultfixtures/ and must
%   never be used for a result.

Y = ns_otfs_demod(y_rx, cfg);
H = Y.';
h_dd = ifft2(H);
end
