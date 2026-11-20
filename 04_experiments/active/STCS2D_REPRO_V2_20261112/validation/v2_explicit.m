function R = v2_explicit()
%V2_EXPLICIT  Validation 2: the explicit observation matrix vs the FFT
% implementation, pointwise.
%
%   (a) the ISFFT computed by explicit double sums equals the matrix form;
%   (b) the TF-domain observation of the delay-Doppler channel, built with
%       an EXPLICIT sensing matrix  A_exp = c*(Em' kron Ek)  (so that
%       vec(H) = A_exp*vec(D)), equals the FFT-built H pointwise;
%   (c) the pilot-restricted system reproduces the same observations.
R = struct();
N = 6; M = 7;                       % NM = 42: small enough for the explicit kron
rng(7, 'twister');
D = complex(randn(N,M) + 1i*randn(N,M));
X = double(rand(N,M) < 0.5);
n = (0:N-1)'; k = (0:N-1);
mm = (0:M-1)'; l = (0:M-1);
Ek = exp(1i*2*pi*(n*k)/N);
Em = exp(-1i*2*pi*(mm*l)/M);
rows = struct('mode',{},'explicit_isfft_maxerr',{}, ...
              'explicit_sensing_maxerr',{},'pilot_obs_maxerr',{});
for m = 1:2
    if m == 1, mode = 'eq7_literal'; else, mode = 'unitary'; end
    EK = stcs_isfft(N, M, mode);
    c = EK.coef;
    Hfft = EK.isf(D);
    % ---- (a) explicit double sum ----------------------------------------
    Hexp = complex(zeros(N,M));
    for nn = 1:N
        for mo = 1:M
            acc = 0;
            for kk = 1:N
                for ll = 1:M
                    acc = acc + D(kk,ll)*exp(1i*2*pi*((nn-1)*(kk-1)/N - (mo-1)*(ll-1)/M));
                end
            end
            Hexp(nn,mo) = c*acc;
        end
    end
    e_a = max(abs(Hexp(:) - Hfft(:)));
    % ---- (b) explicit sensing matrix ------------------------------------
    % vec(A*X*B) = (B^T kron A) vec(X)  -- B^T is the PLAIN transpose
    Aexp = c*kron(Em, Ek);           % (NM x NM); vec(H) = Aexp*vec(D)
    dvec = D(:);
    Hvec = Aexp*dvec;
    e_b = max(abs(Hvec(:) - Hfft(:)));
    % ---- (c) pilot-restricted observation -------------------------------
    [pr, pc] = find(X > 0);
    idx = sub2ind([N M], pr, pc);
    A_pil = diag(X(idx))*Aexp(idx,:);
    Y = Hfft.*X;
    e_c = max(abs(Y(idx) - A_pil*dvec));
    rows(end+1) = struct('mode',mode,'explicit_isfft_maxerr',e_a, ...
        'explicit_sensing_maxerr',e_b,'pilot_obs_maxerr',e_c); %#ok<SAGROW>
end
R.rows = rows;
fprintf('=== V2 explicit matrix vs FFT ===\n');
for k = 1:numel(R.rows)
    r = R.rows(k);
    fprintf('%-14s explicit ISFFT %.3e | explicit A_exp %.3e | pilot obs %.3e\n', ...
        r.mode, r.explicit_isfft_maxerr, r.explicit_sensing_maxerr, r.pilot_obs_maxerr);
end
R.pass = all([R.rows.explicit_isfft_maxerr] < 1e-10) && ...
         all([R.rows.explicit_sensing_maxerr] < 1e-10) && ...
         all([R.rows.pilot_obs_maxerr] < 1e-10);
fprintf('V2 %s\n', pass_str(R.pass));
end
