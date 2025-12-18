function C = generateBezier(P,A,n)
%GENERATEBEZIER Generates Bezier curve

d = size(P,2)-1;
u = linspace(0,1,n);

C = zeros(n,3);
for j = 1:n
    B1 = zeros(1,d+1);
    B2 = zeros(1,d+1);
    Ci = zeros(3,d+1);
    Ci2 = zeros(1,d+1);
    for i = 1:d+1
        B1(i) = factorial(d)/(factorial(i-1)*factorial(d-i+1));
        B2(i) = A(i)*u(j)^(i-1)*(1-u(j))^(d-i+1);
        Ci(:,i) = P(:,i)*B1(i)*B2(i);
        Ci2(:,i) = B1(i)*B2(i);
    end
    C(j,:) = sum(Ci,2)/sum(Ci2);
end

end