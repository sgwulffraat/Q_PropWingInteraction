function Volume = volume(obj)
[X,Y,Z] = obj.getGeometry;
A = zeros(length(X(1,:)),1);
for n = 1:size(X,2)
    A(n) = 2*abs(trapz(Z(:,n),Y(:,n)));
end
Volume = trapz(X(1,:),A);
end