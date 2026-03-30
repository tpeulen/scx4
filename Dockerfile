# Use the official pixi image as a parent image
FROM ghcr.io/prefix-dev/pixi:latest

# Set the working directory in the container
WORKDIR /app

# Copy the pixi.toml and pixi.lock files to the container
COPY pixi.toml pixi.lock ./

# Install dependencies
# We also install some basic system dependencies that might be needed by IMP/RMF on Linux
RUN apt-get update && apt-get install -y \
    libgl1 \
    && rm -rf /var/lib/apt/lists/*

RUN pixi install

# Copy the rest of the application code to the container
COPY . .

# Run tests by default
CMD ["pixi", "run", "test"]
