function y = CST2side(CST,Xin,zeta)
% Build side of an airfoil using CST coefficients.
% Input:
% CST: Class Shape Transformation coefficients for this side
% Xin: x-coordinates to build y-coordinates at
% zeta: vertical offset of trailing edge (positive = upwards)
% Output:
% y: y-coordinates in a column

chord = max(Xin);
X = reshape(Xin./chord,length(Xin),1); % guarantee correct format x

N1 = 0.5;   % Class function N1
N2 = 1;     % Class function N2

n = length(CST)-1;

y = zeros(size(X));
% Evaluate required functions for each X-ordinate
for i = 1:length(X)
    
    %calculate Class Function for x(i):
    Class(i) = (X(i)^N1)*(1-X(i))^N2;
    
    %calculate Shape Functions at x(i)
    Shape(i) = 0;  %Shape function initially zero
    for j = 0:n
        Krnu = factorial(n)/(factorial(j)*factorial(n-j));
        Shape(i) = Shape(i) + CST(j+1)*Krnu*(1-X(i))^(n-j)*X(i)^(j);
    end
    
    %calculate surface ordinates at x(i)
    y(i) = Class(i)*Shape(i) + X(i)*zeta;
    
%     Thickness(i) = Class(i)*(Shape(i)-Sl(i))/2; %calculate thickness distribution !TE thickness ignored!
%     Camber(i) = Class(i)*(Shape(i)+Sl(i))/2;    %calculate camber distribution !TE thickness ignored!
end
y = y.*chord;
end