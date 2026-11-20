function A = ep5_dict(C, tx, k_list, l_list, obsIndex)
% EP5_DICT -- channel-independent dictionary of the CP-OTFS chain.
%
%   A(:,q) = RX( delay_{l_q}(tx) .* exp(j2*pi*k_q*n/ns) )(obsIndex)
%
% Column q is the noiseless response of the physical link to the basis
% component "transmitted waveform delayed by l_q samples and shifted to the
% Doppler frequency k_q".  The dictionary contains NO channel: the physical
% channel enters only through the truth coefficients h (see ep5_truth), so
%   y_clean = A * h_true  (exactly, up to the Doppler truncation)
%
% 2026-10-29
ns = C.ns;
n = (0:ns-1).';
[kg, lg] = meshgrid(k_list, l_list);   % k SLOW, l FAST (the production's order)
kk = kg(:); ll = lg(:);
Q = numel(kk);
A = complex(zeros(numel(obsIndex), Q));
for q = 1:Q
    l = ll(q); k = kk(q);
    if l == 0
        d = tx;
    else
        d = [zeros(l,1); tx(1:end-l)];
    end
    b = d .* exp(1i*2*pi*k*n/ns);
    Y = ep5_otfs_rx(b, C);
    A(:,q) = Y(obsIndex);
end
end
