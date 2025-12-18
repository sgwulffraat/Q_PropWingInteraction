function [vertices,faces]=getfaces(x,y,z)
l=size(x,1); 
h=size(x,2); 
nn=1;
n=zeros(l,h);
vertices=zeros(l*h,3);
  for i=1:l
    for j=1:h
      n(i,j)=nn; 
      vertices(nn,:)=cat(2,x(i,j),y(i,j),z(i,j)); 
      nn=nn+1;
    end
  end
  
  nn=0;
  for i=1:(l-1)
      for j=1:(h-1)
          
              
              faces(2*nn+1,:)=cat(2,n(i,j),n(i+1,j),n(i+1,j+1));
              faces(2*nn+2,:)=cat(2,n(i,j),n(i+1,j+1),n(i,j+1));
              nn=nn+1;
         
      end
  end
end