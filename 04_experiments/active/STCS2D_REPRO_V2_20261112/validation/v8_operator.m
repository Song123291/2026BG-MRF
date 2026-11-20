function R = v8_operator()
%V8_OPERATOR  Validation 8: the delay-Doppler operator and its adjoint.
%
%   The operator used by every method is
%       H = ISFFT(D) = c * Ek * D * Em          (Eq.(7))
%       y_pilot = H(idx)                       (the pilot positions)
%   so that, in vec form, A = c*(Em (x) Ek) and A^H = c*(Em' (x) Ek').
%   Checks:
%     (a) <A^H r, D>  ==  <r, A D>   (the adjoint identity, pointwise);
%     (b) one EXPLICIT column of A (computed cell by cell) equals the
%         column produced by the FFT implementation;
%     (c) the column Gram is NOT (P c^2) I: a random pilot mask destroys the
%         orthogonality of the partial-DFT columns.  This is REPORTED (it is
%         the reason the Gram deviates), not asserted.
R = struct();
rng(20261118, 'twister');
N = 9; M = 11;
EK = stcs_isfft(N, M, 'unitary');
c = EK.coef;
n = (0:N-1)'; k = (0:N-1);
mm = (0:M-1)'; l = (0:M-1);
Ek = exp(1i*2*pi*(n*k)/N); Em = exp(-1i*2*pi*(mm*l)/M);
X = double(rand(N,M) < 0.5);
[pr, pc] = find(X > 0);
idx = sub2ind([N,M], pr, pc);
D = complex(randn(N,M) + 1i*randn(N,M));
% --- (a) the adjoint identity ---------------------------------------------
r = complex(randn(numel(idx),1) + 1i*randn(numel(idx),1));
Dhr = stcs_apply_opH(c, Ek, Em, r, idx);
Ad  = stcs_apply_op(c, Ek, Em, D, idx);
lhs = sum(conj(D(:)).*Dhr(:));
rhs = sum(conj(Ad).*r);
e_adj = abs(lhs - rhs)/max(abs(rhs), eps);
% --- (b) one explicit column vs the FFT column ----------------------------
id = 17;
kk = mod(id-1,N)+1; ll = floor((id-1)/N)+1;
D1 = complex(zeros(N,M)); D1(id) = 1;
col_fft = stcs_apply_op(c, Ek, Em, D1, idx);
col_exp = complex(zeros(numel(idx),1));
for jj = 1:numel(idx)
    p = idx(jj);
    nn_ = mod(p-1,N)+1; mm_ = floor((p-1)/N)+1;
    col_exp(jj) = c*Ek(nn_,kk)*Em(mm_,ll);
end
e_col = max(abs(col_fft - col_exp));
% --- (c) the Gram is not the identity (reported) --------------------------
tmp = stcs_apply_op(c, Ek, Em, D, idx);
Dh = stcs_apply_opH(c, Ek, Em, tmp, idx);
e_gram_id = max(abs(Dh(:) - (numel(idx)*c^2)*D(:)))/max(norm(D(:)),eps);
R = struct('adjoint_relerr',e_adj,'column_maxerr',e_col, ...
           'gram_vs_identity_relerr',e_gram_id);
R.pass = e_adj < 1e-12 && e_col < 1e-12;
fprintf('=== V8 operator / adjoint ===\n');
fprintf('adjoint identity rel.err          = %.3e\n', e_adj);
fprintf('explicit column vs FFT column     = %.3e\n', e_col);
fprintf('the column Gram vs P*c^2*I (an observation, not a criterion): %.3e\n', e_gram_id);
fprintf('V8 %s\n', pass_str(R.pass));
end
