function y = cosspace(x1,x2,n)
%COSSPACE cosine distributed vector
%  COSSPACE(X1, X2) generates a row vector of 100 cosine distributed points
%  between X1 and X2.
%
%  COSSPACE(X1, X2, N) generates N points between X1 and X2.
%  For N = 1, COSSSPACE returns X2

if nargin == 2
    n = 100;
elseif n == 1
    y = x2;
    return
else
    n = floor(double(n));
end

y = x1 + fliplr((cos(linspace(0,pi,n)) + 1)/2)*(x2-x1);

end

