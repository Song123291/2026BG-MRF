% identity_group: EST

function pb = dd_shift_paths(paths, C, dc_samples, dnu_hz)
%DD_SHIFT_PATHS  Apply model B's refit to the path list.
%   pb = dd_shift_paths(paths, C, dc_samples, dnu_hz)
%
%   delta_c  : a common delay offset [samples] -> the path delays.
%   delta_nu : a common Doppler offset [Hz] -> nu_extra_hz, the carrier
%              phase's offset that the propagator really applies. (The
%              carrier phase's rate is otherwise DERIVED from the delay
%              rate, so without this field the fitted Doppler offset
%              would live in the fit only and would never reach the
%              evaluated model.)
%
%   THIS FUNCTION IS THE ONLY BRIDGE BETWEEN THE FIT AND THE EVALUATED
%   MODEL, so the acceptance suite tests it directly (property P7).

pb = paths;
Ts = C.waveform.ts_s;
if ~isfield(pb, 'nu_extra_hz')
    for q = 1:numel(pb)
        pb(q).nu_extra_hz = 0;
    end
end
for p = 1:numel(pb)
    pb(p).delay_s = pb(p).delay_s + dc_samples * Ts;
    pb(p).nu_extra_hz = pb(p).nu_extra_hz + dnu_hz;
end
end
