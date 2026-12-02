% identity_group: EST

function [h_dd, H] = ns_dd_response(y_rx, cfg)
%NS_DD_RESPONSE  Delay-Doppler channel response from a received waveform.
%   [h_dd, H] = ns_dd_response(y_rx, cfg)
%
%   y_rx : the received sequence (CP first) produced by the FLAT pilot
%          (the DD grid filled with ones, whose transmitted waveform is a
%          time-domain impulse at n = 0).
%   cfg  : config struct
%
%   H    : the received DD grid, N-by-M (row = Doppler bin, column = delay
%          bin). For the flat pilot the received DD grid equals the
%          DD-DOMAIN TRANSFER FUNCTION of the channel, because the OTFS
%          delay-Doppler grid diagonalises the channel: Y_DD = X_DD .* H.
%   h_dd : the DD-DOMAIN IMPULSE RESPONSE, ifft2(H). A path with excess
%          delay delta samples and Doppler nu appears as a peak at
%          k = delta*M*df and l = nu*N/df, with the frame's finite length
%          and the fractional-delay filter setting the peak's width.
%
%   The mapping is exact for the ideal circular model: ifft2 of
%   g*exp(-1j*2*pi*(l*nu/df + k*delta*M*df)) is g at (l,k) and zero
%   elsewhere, so h_dd has the path gains as its peak amplitudes.

Y = ns_otfs_demod(y_rx, cfg);
H = Y;
h_dd = ifft2(H);
end
