% identity_group: EST

function [a_m, model] = ns_polarization(rs, n, xpr_db)
%NS_POLARIZATION  Standard polarisation reduction for a CDL ray.
%   [a_m, model] = ns_polarization(rs, n, xpr_db)
%
%   WHAT THE STANDARD ACTUALLY SPECIFIES (TR 38.901 V14.0.0):
%     * There is NO per-ray polarisation ANGLE anywhere in the model. An
%       exhaustive search of both V14.0.0 and V15.3.0 found only:
%         - the per-ray cross polarisation power ratio kappa_{n,m}
%           (7.7-0b: kappa = 10^(X/10), the profile's XPR, identical for
%            every ray of a fixed CDL profile), and
%         - FOUR independent initial phases per ray, each drawn uniform
%           on (-pi, pi] (Sec.7.5 Step 10, printed p35).
%     * The 2x2 polarisation matrix inside (7.5-22) / (7.5-28) is
%           [ exp(j*Phi_thth)              kappa^(-1/2)*exp(j*Phi_thph) ]
%           [ kappa^(-1/2)*exp(j*Phi_phth) exp(j*Phi_phph)            ]
%       i.e. the 1/sqrt(kappa) factor sits on the two off-diagonal
%       (cross polarised) entries and the diagonal entries have unit
%       amplitude.
%
%   DECLARED ANTENNA CONFIGURATION (this round):
%     * Satellite (Tx): CIRCULAR polarisation, as TR 38.811 Table 4.4-1
%       NOTE 2 (p23) states the space-borne platform "typically employs
%       circular polarization":  F_tx = (1/sqrt(2))*[1; j].
%     * UE (Rx): a single VERTICALLY linearly polarised element, 0 dBi
%       omnidirectional (TR 38.811 Table 4.4-1, handheld S band), so the
%       received field pattern is F_rx = [1; 0].
%     * The received coefficient of ray m is then the theta row of the
%       matrix times F_tx:
%           a_m = (1/sqrt(2)) * exp(j*Phi_thth)
%               + (j/sqrt(2)) * kappa^(-1/2) * exp(j*Phi_thph)
%
%   WHY THIS USES THE XPR INSTEAD OF QUOTING IT:
%     A theta-to-theta link would cancel the off-diagonal entries and
%     leave kappa without any effect (the standard says exactly that:
%     "If polarisation is not considered, the 2x2 polarisation matrix can
%     be replaced by the scalar exp(j*Phi)"). With the registered
%     circular Tx and linear Rx the kappa^(-1/2) term survives, the mean
%     received power factor is (1 + 1/kappa)/2 and the polarisation
%     mismatch loss lands close to the 3 dB that TR 38.811 NOTE 2 quotes.
%
%   All four initial phases are drawn from the stream in the standard's
%   order; only the two that enter the theta row are used by this
%   single-pol reduction, and that is recorded in the output.

kappa = 10^(xpr_db/10);

phi_thth = pi*(2*rand(rs, n, 1) - 1);        % uniform on (-pi, pi]
phi_thph = pi*(2*rand(rs, n, 1) - 1);
phi_phth = pi*(2*rand(rs, n, 1) - 1);        % drawn per the standard, not used by this reduction
phi_phph = pi*(2*rand(rs, n, 1) - 1);        % drawn per the standard, not used by this reduction

a_m = (1/sqrt(2))*exp(1j*phi_thth) + (1j/sqrt(2))*(1/sqrt(kappa))*exp(1j*phi_thph);

model = struct();
model.xpr_db = xpr_db;
model.kappa = kappa;
model.tx_polarisation = 'circular (F_tx = [1; j]/sqrt(2))';
model.rx_polarisation = 'linear vertical single element (F_rx = [1; 0])';
model.phase_distribution = 'uniform on (-pi, pi] per ray (TR 38.901 Sec.7.5 Step 10)';
model.expected_received_power_factor = (1 + 1/kappa)/2;
model.expected_loss_db = -10*log10((1 + 1/kappa)/2);
model.note = 'polarisation mismatch is INCLUDED (not excluded); see docs/SOURCES.md';
end
