FROM gcc:16

ARG DEBIAN_FRONTEND=noninteractive
ARG CXX_STANDARD=26
ARG ENABLE_REFLECTION=ON

# 1. System build & runtime dependencies (Debian 13 Trixie)
RUN apt-get update -qq && apt-get install -y --no-install-recommends \
    cmake \
    git \
    pkg-config \
    libbotan-2-dev \
    libcrypto++-dev \
    libboost-dev \
    libboost-system-dev \
    libboost-date-time-dev \
    libboost-regex-dev \
    libboost-test-dev \
    libjsoncpp-dev \
    uuid-dev \
    zlib1g-dev \
    libssl-dev \
    libmariadb-dev \
    libsqlite3-dev \
    libpq-dev \
    libc-ares-dev \
    libbrotli-dev \
    libyaml-cpp-dev \
    libhiredis-dev \
    picojson-dev \
    librdkafka-dev \
    libssh-dev \
    nlohmann-json3-dev \
    && rm -rf /var/lib/apt/lists/*

# 2. Drogon v1.9.9 (provides drogon/HttpMiddleware.h)
RUN git clone --depth 1 --branch v1.9.9 --recurse-submodules --shallow-submodules \
      https://github.com/drogonframework/drogon.git /tmp/drogon \
    && cmake -S /tmp/drogon -B /tmp/drogon/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=/usr/local \
      -DBUILD_EXAMPLES=OFF \
      -DBUILD_TESTING=OFF \
      -DBUILD_POSTGRESQL=ON \
      -DBUILD_MYSQL=ON \
      -DBUILD_SQLITE=ON \
      -DBUILD_REDIS=ON \
      -DBUILD_ORM=ON \
      -DBUILD_CTL=ON \
      -DBUILD_YAML_CONFIG=ON \
    && cmake --build /tmp/drogon/build -j"$(nproc)" \
    && cmake --install /tmp/drogon/build \
    && rm -rf /tmp/drogon \
    && ldconfig

# 3. Additional C++ libraries not packaged in Debian apt
RUN set -eux; \
    git clone --depth 1 https://github.com/mkulke/ftplibpp.git /tmp/ftplibpp; \
    make -C /tmp/ftplibpp && make -C /tmp/ftplibpp install; \
    \
    git clone --depth 1 --branch v0.7.0 https://github.com/Thalhammer/jwt-cpp.git /tmp/jwt-cpp; \
    cp -r /tmp/jwt-cpp/include/jwt-cpp /usr/local/include/; \
    mkdir -p /usr/local/include/picojson; \
    ln -sfn /usr/include/picojson.h /usr/local/include/picojson/picojson.h; \
    \
    git clone --depth 1 --branch 0.23.0 https://github.com/karastojko/mailio.git /tmp/mailio; \
    cmake -S /tmp/mailio -B /tmp/mailio/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DMAILIO_BUILD_EXAMPLES=OFF \
      -DMAILIO_BUILD_TESTS=OFF \
      -DBUILD_SHARED_LIBS=ON; \
    cmake --build /tmp/mailio/build -j"$(nproc)"; \
    cmake --install /tmp/mailio/build; \
    \
    git clone --depth 1 --branch 2.2.0 https://github.com/boostorg/pfr.git /tmp/pfr; \
    mkdir -p /usr/local/include/boost; \
    cp -r /tmp/pfr/include/boost/pfr /tmp/pfr/include/boost/pfr.hpp /usr/local/include/boost/; \
    \
    git clone --depth 1 --branch v1.3.2 https://github.com/boost-ext/di.git /tmp/di; \
    cp /tmp/di/include/boost/di.hpp /usr/local/include/boost/; \
    cp -r /tmp/di/extension/include/boost/di /usr/local/include/boost/; \
    \
    git clone --depth 1 --branch v2023.03.07 https://github.com/morganstanley/modern-cpp-kafka.git /tmp/kafka; \
    cp -r /tmp/kafka/include/kafka /usr/local/include/; \
    \
    git clone --depth 1 --branch v3.7.1 https://github.com/google/fruit.git /tmp/fruit; \
    cmake -S /tmp/fruit -B /tmp/fruit/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DFRUIT_BUILD_TESTS=OFF \
      -DFRUIT_USES_BOOST=ON \
      -DBUILD_SHARED_LIBS=ON; \
    cmake --build /tmp/fruit/build -j"$(nproc)"; \
    cmake --install /tmp/fruit/build; \
    \
    rm -rf /tmp/ftplibpp /tmp/jwt-cpp /tmp/mailio /tmp/pfr /tmp/di /tmp/kafka /tmp/fruit; \
    ldconfig

WORKDIR /app
COPY . .

# 4. Build HelloDrogon with GCC 16 and C++26 (optional -freflection)
RUN cmake -S . -B build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_CXX_STANDARD="${CXX_STANDARD}" \
      -DENABLE_REFLECTION="${ENABLE_REFLECTION}" \
    && cmake --build build -j"$(nproc)"

EXPOSE 5555

CMD ["./build/HelloDrogon"]
