function R = v3_bg_quad()
%V3_BG_QUAD  Validation 3: the single-coefficient Bernoulli-Gaussian
% posterior against an independent numerical integration.
%
%   posterior:  p(d|dpri) ~ [ rho*CN(d;0,sd2) + (1-rho)*delta(d) ] * CN(d;dpri,vpri)
%   The continuous part is integrated on a fine grid over the complex plane;
%   the ATOM at d=0 (from the inactive component) is added analytically.
%   Checked: posterior mean and posterior variance.
R = struct();
rng(20261113, 'twister');
cases = [ ...
    0.50  0.20  0.10   0.50   0.50;    % rho  vpri sd2  Re(dpri) Im(dpri)
    0.50  0.20  1.00   0.00   0.00;
    0.10  0.05  0.50   0.30  -0.20;
    0.90  1.00  0.25  -0.50   0.40;
    0.50  1e-3  1.00   0.20   0.20 ];
rows = struct('rho',{},'vpri',{},'sd2',{},'dpri',{},'mean_err',{},'var_err',{}, ...
              'num_mean',{},'num_var',{});
for c = 1:size(cases,1)
    rho = cases(c,1); vpri = cases(c,2); sd2 = cases(c,3);
    dpri = complex(cases(c,4), cases(c,5));
    % ---- the closed form ------------------------------------------------
    [m_cf, v_cf] = stcs_bg_posterior(dpri, vpri, rho, sd2);
    % ---- the numerical integration --------------------------------------
    s = 4.0; ngrid = 401;
    ax = linspace(-s, s, ngrid);
    [RE, IM] = meshgrid(ax, ax);
    Dg = complex(RE, IM);
    dens = rho * (1/(pi*sd2)) * exp(-abs(Dg(:)).^2/sd2) .* ...
           (1/(pi*vpri)) .* exp(-abs(Dg(:)-dpri).^2/vpri);
    % the atom at d = 0
    atom = (1-rho) * (1/(pi*vpri)) * exp(-abs(dpri).^2/vpri);
    Z = sum(dens)*((2*s/(ngrid-1))^2) + atom;
    m_num = sum(Dg(:).*dens)*((2*s/(ngrid-1))^2)/Z;      % the atom sits at 0
    v_num = sum(abs(Dg(:)-m_num).^2 .* dens)*((2*s/(ngrid-1))^2)/Z ...
            + atom*abs(0-m_num)^2/Z;
    rows(end+1) = struct('rho',rho,'vpri',vpri,'sd2',sd2,'dpri',dpri, ...
        'mean_err', abs(m_num - m_cf), 'var_err', abs(v_num - v_cf), ...
        'num_mean', m_num, 'num_var', v_num); %#ok<SAGROW>
end
R.rows = rows;
fprintf('=== V3 BG posterior vs numerical integration ===\n');
fprintf('%6s %10s %10s %12s %12s %12s\n','rho','vpri','sd2','|dErr|','|vErr|','var');
for k = 1:numel(rows)
    r = rows(k);
    fprintf('%6.2f %10.4g %10.4g %12.3e %12.3e %12.4f\n', r.rho, r.vpri, r.sd2, ...
        r.mean_err, r.var_err, r.num_var);
end
R.pass = all([rows.mean_err] < 2e-4) && all([rows.var_err] < 2e-4);
fprintf('V3 %s\n', pass_str(R.pass));
end
