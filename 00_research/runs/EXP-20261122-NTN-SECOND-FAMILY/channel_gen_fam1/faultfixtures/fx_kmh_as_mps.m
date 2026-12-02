function nu = fx_kmh_as_mps(aoa_az_deg, zoa_deg, v_ue_kmh, v_azimuth_deg, cfg)
%FX_KMH_AS_MPS  FAULT FIXTURE: the UE speed is used as m/s instead of km/h.
%   Deliberately broken copy of src/ns_doppler.m: the conversion
%   v_kmh/3.6 is missing, so every Doppler is 3.6 times too large.
%   NOT part of the frozen identity.

fc = cfg.geometry.fc_hz;
c  = cfg.geometry.c_light_mps;
v_mps = v_ue_kmh;                      % FAULT: no /3.6 conversion

phi = aoa_az_deg*pi/180;
th  = zoa_deg*pi/180;
phiv = v_azimuth_deg*pi/180;

nu = (fc/c) * v_mps * sin(th) .* cos(phi - phiv);
end
