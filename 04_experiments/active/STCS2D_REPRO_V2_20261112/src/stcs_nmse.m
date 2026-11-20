function nm = stcs_nmse(Dhat, D)
%STCS_NMSE  The paper's NMSE, computed correctly.
%
%   Paper Sec.IV-A:  NMSE = ||Dhat - D||_F^2 / ||D||_F^2
%
%   The Frobenius norm of a MATRIX must be taken over the VECTORISED matrix:
%       sum(abs(Dhat(:) - D(:)).^2) / sum(abs(D(:)).^2)
%   NOTE: MATLAB's norm(A) for a matrix is the SPECTRAL (2-) norm, not the
%   Frobenius norm; using it silently inflates every NMSE by the factor
%   ||D||_F^2 / ||D||_2^2 (8x, i.e. +9 dB, for the 8-tap ETU channel used in
%   the paper's setting).  This function is the single definition used
%   everywhere in V2.
%
%   Input: Dhat, D are numeric arrays of the same size.
%   Output: scalar NMSE (linear, >= 0).  NaN inputs -> NaN (never hidden).
den = sum(abs(D(:)).^2);
if ~isfinite(den) || den <= 0
    nm = NaN;
    return;
end
nm = sum(abs(Dhat(:) - D(:)).^2) / den;
end
