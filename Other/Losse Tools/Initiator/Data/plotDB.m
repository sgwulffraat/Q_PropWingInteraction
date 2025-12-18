%plot engines

L = length(DB);
m = zeros(1,L); t=m;
for i = 1:L
    m(i)=DB(i).EngineMass;
    t(i)=DB(i).StaticThrust;
end
plot(m,t,'o')