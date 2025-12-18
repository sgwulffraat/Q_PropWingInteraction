clear all
close all
clc

t = linspace(0,0.5*pi,11)

a = 0.3

b = 0.1464

X = (a)*cos(t-pi)+0.3

Y = b*sin(pi-t)

plot(X,Y)