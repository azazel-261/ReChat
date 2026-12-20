# ReChat
## a Zig client-server messaging app/protocol

### BE AWARE: THE CLIENT IS INCREDIBLY BASIC AS OF RIGHT NOW! I'M HOPING TO IMPROVE IT AND MAKE A GUI FOR IT LATER ON
![preview](readme_resources/preview.png)

## Why? 
This question was asked by my roommate, who looked me dead in the eye and asked why write a server in a memory unsafe language. Short answer is - i don't value my sanity. Looong answer is that i really wanted to try using Zig for more things, as i think it's a very cool language, and i thought a server like this would be a great way to practice

## What cool things can it do? 
- Send and receive messages, obviously
- Automatically remember your username! The client sends it to the server once, and after that it's attached to the socket
- Send alerts when someone joins or leaves 

## How 2 get it: 

First and foremost, decide how you want to acquire the executable! You can either grab a ready-made one for linux or build it yourself

### Precompiled (linux only):

You can find precompiled binaries in the [Releases section](https://github.com/azazel-261/ReChat/releases)
AFAIK those are static and don't link against dynamic libraries or need a runtime 

### Build from source:

Fairly straight forward! Simply clone the repo with

`git clone https://github.com/azazel-261/ReChat/ && cd ReChat`

then run 

`zig build`

## How 2 use it:

Sorry, i don't have a server for this hosted anywhere, so you'll have to make one yourself. Don't worry, for testing purposes on a local machine it's as easy as running the `RCServer` executable

Once you have a server up, join from a client by running the `RCClient`. You'll have to enter the server address (usually `127.0.0.1` if you're running it locally) and to choose a username. Don't leave it empty! 

When you're in, the messages will start showing up on your screen! To type one of your own, press **enter**, a prompt (like this: `> `) will appear. Type your message and press **enter** again to send it

You can stop both the server and the client with **Ctrl+C**

## Resources used: 

- The zig standard library docs
- zig.guide website