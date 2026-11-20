function F=hm_frame(C)
% HM_FRAME -- the transmitted DD frame of this round.
%
% Only the PILOT-ONLY mode of the source round is needed here
%   .../wv_frame.m  (mode 'PILOT_ONLY')
% The pilot sits alone at DD (row 33, col 65) = Doppler cell 0, delay
% cell 64, with unit amplitude.  No data symbol is transmitted, so the
% received DD grid is the "pilot-equivalent DD response" of the source
% round: it is NOT a vector of physical path gains.
X=complex(zeros(C.N,C.M));
X(C.pilot_row0+1,C.pilot_col0+1)=C.pilot_symbol;
s=hm_modulate(X);
nz=find(abs(s)>0);
tx=hm_add_cp(s,C.cp_samples);
F=struct('X',X,'s',s,'tx',tx,'mode','PILOT_ONLY', ...
    'frame_energy',sum(abs(X(:)).^2), ...
    'tx_energy',sum(abs(s).^2), ...
    'nz_count',numel(nz),'nz_first',nz(1),'nz_spacing',unique(diff(nz(:))), ...
    'cp_is_zero',all(tx(1:C.cp_samples)==0));
end
