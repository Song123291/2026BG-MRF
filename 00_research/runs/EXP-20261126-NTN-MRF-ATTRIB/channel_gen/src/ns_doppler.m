% identity_group: EST

function nu = ns_doppler(aoa_az_deg, zoa_deg, v_ue_kmh, v_azimuth_deg, cfg)
%NS_DOPPLER  Per-ray Doppler from the arrival direction and the UE velocity.
%   nu = ns_doppler(aoa_az_deg, zoa_deg, v_ue_kmh, v_azimuth_deg, cfg)
%
%   Receiver frame: local east-north-up at the UE, azimuth measured
%   clockwise from north, zenith angle measured from up.
%   The unit vector pointing from the receiver TOWARD the source is
%       u = [sin(theta)*cos(phi), sin(theta)*sin(phi), cos(theta)]
%   and the plane-wave phase for a moving receiver gives
%       nu = f_inst - f_c = -(fc/c) * (u_prop . v) = +(fc/c) * (u . v)
%          = (fc/c) * |v| * sin(theta) * cos(phi - phi_v)
%   The sign convention is fixed: a source in the direction of motion
%   (phi = phi_v, theta = 90 deg) yields a POSITIVE Doppler.
%
%   The satellite's own motion is NOT included here: it is the common
%   frequency offset registered separately in protocol/CONFIG.json and
%   applied to the whole waveform at the transmitter.

fc = cfg.geometry.fc_hz;
c  = cfg.geometry.c_light_mps;
v_mps = v_ue_kmh/3.6;

phi = aoa_az_deg*pi/180;
th  = zoa_deg*pi/180;
phiv = v_azimuth_deg*pi/180;

nu = (fc/c) * v_mps * sin(th) .* cos(phi - phiv);
end
