# ReChat
## a Zig client-server messaging app/protocol

# TERRA REVIEWERS LOOKING FOR V1, YOU CAN FIND IT [HERE](https://github.com/azazel-261/ReChat/tree/v0.0.1)
![preview](readme_resources/preview.png)

## Changes since v0.0.1:
- Client now has a fully functioning GUI 
- Server-side improvements (e.g. trimming extra whitespaces/other empty characters from names and messages)
- Improvements to the communication, like hearbeat packets to check for connection
- Server broadcasts separated from other messages 
- Onboarding (like entering the server address and picking a name) now highlights fields with invalid inputs

## Why? 
This question was asked by my roommate, who looked me dead in the eye and asked why write a server in a memory unsafe language. Short answer is - i don't value my sanity. Looong answer is that i really wanted to try using Zig for more things, as i think it's a very cool language, and i thought a server like this would be a great way to practice. This project now includes a full gui! This was kind of a lot, since this was my first time working with immediate-mode GUIs, but i still think i did pretty well :3

## Known issues:

The GUI client just straight up hangs when you try to connect to a server that cannot be reached, because connecting to a tcp socket with a timeout (a.k.a. preventing this behavior) is straght up not implemented in zig yet lmao (as of writing this ofc)

Some other hanging issues might also stem from this 

## Acquiring an executable: 

Please make sure you have the required dynamic libraries:

- libX11.so.6
- libxcb.so.1
- libXau.so.6
- libXdmcp.so.6

You can often download them by simply running the appropriate command for your distro: 

### Debian/Ubuntu:
`sudo apt install libx11-6 libxcb1 libxau6 libxdmcp6`

### Arch: 
`sudo pacman -S libx11 libxcb libxau libxdmcp`

### Fedora:
`sudo dnf install libX11 libxcb libXau libXdmcp`

### OpenSuse:
`sudo zypper install libX11-6 libxcb1 libXau6 libXdmcp6`

### Alpine:
`sudo apk add libx11 libxcb libxau libxdmcp`

^ Those were taken from The Internet, cause i don't actually use every distro under the sun. Please don't come after me if they don't work

### Precompiled (linux only):

You can find precompiled binaries in the [Releases section](https://github.com/azazel-261/ReChat/releases)

### Build from source:

Fairly straight forward! Simply clone the repo with

`git clone https://github.com/azazel-261/ReChat/ && cd ReChat`

then run 

`zig build -Doptimize=safe`

## How 2 use it:

Sorry, i don't have a server for this hosted anywhere, so you'll have to make one yourself. Don't worry, for testing purposes on a local machine it's as easy as running the `RCServer` executable

You can start the server on your local machine by running the `RCServer` executable. It defaults to using port 4004 (dunno why i just picked a number)

You can stop the server by pressing **Ctrl+C** in the server console

To run the client, launch the `RCClient executable`. It will launch you into the gui, from where you can enter the server address and port (If the server is on the same machine just enter `127.0.0.1` as the address, port is usually `4004`). You can then pick a desired username (Please note that you can't have an empty username!) and start chatting!

Once in, simply enjoy

## Resources used: 

- The [dvui](https://github.com/david-vanderson/dvui) zig immediate-mode GUI library 
- The zig standard library docs
- zig.guide website