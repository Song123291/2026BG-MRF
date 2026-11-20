function nu=hm_doppler_estimate(g,Lmax,fs)
% HM_DOPPLER_ESTIMATE -- the per-path Doppler from the phase slope of the
% complex autocorrelation of the path gain.
%
% Same estimator as the source round (wv_checks.m, doppler_estimate):
% the path gain of the toolbox is a CARRIER rotation at the path Doppler
% times a Jakes envelope; the envelope carries no phase slope, so the
% phase of the autocorrelation turns at 2*pi*nu/fs.
%
% The FFT is zero padded to twice the record length, so the circular
% correlation of the padded sequence IS the linear correlation of the
% record over the lags used here.
n=numel(g);
G=fft(g,2*n);
ac=ifft(abs(G).^2);
L=(0:Lmax).';
ph=unwrap(angle(ac(1:Lmax+1)));
c=polyfit(L,ph,1);
nu=c(1)*fs/(2*pi);
end
