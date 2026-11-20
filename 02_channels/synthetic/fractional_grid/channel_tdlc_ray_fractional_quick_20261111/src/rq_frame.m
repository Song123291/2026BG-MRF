function F=rq_frame(C)
% RQ_FRAME -- the transmitted DD frame of this round.
%
% The pilot alone at DD (row 33, col 65) = Doppler cell 0, delay cell 64,
% with unit amplitude.  No data symbol is transmitted, so the received DD
% grid is the "pilot-equivalent DD response" of the source round: it is
% NOT a vector of physical path gains.
X=complex(zeros(C.N,C.M));
X(C.pilot_row0+1,C.pilot_col0+1)=C.pilot_symbol;
s=rq_modulate(X);
nz=find(abs(s)>0);
tx=rq_add_cp(s,C.cp_samples);
F=struct('X',X,'s',s,'tx',tx,'mode','PILOT_ONLY', ...
    'frame_energy',sum(abs(X(:)).^2),'tx_energy',sum(abs(s).^2), ...
    'nz_count',numel(nz),'nz_first',nz(1),'nz_spacing',unique(diff(nz(:))), ...
    'nz_last',nz(end),'cp_is_zero',all(tx(1:C.cp_samples)==0));
end
